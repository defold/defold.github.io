"""Exercise the Pages workflow steps without publishing or contacting GitHub."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[1]


def workflow(name):
    return yaml.safe_load((ROOT / ".github/workflows" / name).read_text(encoding="utf-8"))


def script(job, step_id):
    return next(step["run"] for step in job["steps"] if step.get("id") == step_id)


class PagesDeploymentTests(unittest.TestCase):
    def test_both_publishers_use_the_same_queue_and_pass_the_built_revision(self):
        build = workflow("build_site.yml")
        update = workflow("update_site.yml")
        deploy = workflow("deploy_pages.yml")["jobs"]["deploy"]
        self.assertNotIn("concurrency", build)
        self.assertEqual(update["concurrency"]["queue"], "max")
        self.assertEqual(deploy["concurrency"]["queue"], "max")
        self.assertNotEqual(deploy["concurrency"]["group"], update["concurrency"]["group"])
        for caller, revision in [
            (build, "${{ github.sha }}"),
            (update, "${{ needs.update_site.outputs.source_sha }}"),
        ]:
            job = caller["jobs"]["deploy"]
            self.assertEqual(job["uses"], "./.github/workflows/deploy_pages.yml")
            self.assertEqual(job["with"]["source_sha"], revision)
            self.assertEqual(job["permissions"]["contents"], "read")

    def test_only_the_current_revision_can_publish(self):
        deploy = workflow("deploy_pages.yml")["jobs"]["deploy"]
        publish = next(s for s in deploy["steps"] if s.get("uses", "").startswith("actions/deploy-pages@"))
        self.assertEqual(publish["if"], "steps.revision.outputs.current == 'true'")
        check = script(deploy, "revision")
        for source, response, success, current in [
            ("new", "echo new", True, True),
            ("old", "echo new", True, False),
            ("new", "return 1", False, False),
            ("new", "echo", False, False),
            ("", "echo new", False, False),
        ]:
            with self.subTest(source=source, response=response), tempfile.NamedTemporaryFile() as output:
                result = subprocess.run(
                    ["bash", "-ec", "gh() { " + response + "; }\n" + check],
                    env={"SOURCE_SHA": source, "GITHUB_OUTPUT": output.name},
                    capture_output=True, text=True,
                )
                self.assertEqual(result.returncode == 0, success, result.stderr)
                self.assertEqual(b"current=true" in output.read().splitlines(), current)

    def test_import_rebuilds_only_when_rebase_changes_the_tree(self):
        commit = script(workflow("update_site.yml")["jobs"]["update_site"], "commit")
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp) / "site"
            output = Path(tmp) / "output"
            env = dict(
                os.environ,
                GITHUB_OUTPUT=str(output),
                PYTHON=sys.executable,
                UPDATE=str(ROOT / "update.py"),
                GIT_CONFIG_GLOBAL=os.devnull,
            )

            def git(*args):
                return subprocess.check_output(["git", *args], cwd=repo, env=env, text=True).strip()

            # Use a local remote and the real commit command. Stub only the build tools.
            repo.mkdir()
            git("init", "-q", "-b", "master")
            git("init", "-q", "--bare", "-b", "master", "../remote")
            git("remote", "add", "origin", "../remote")
            git("config", "user.name", "Test")
            git("config", "user.email", "test@example.com")
            git("commit", "--allow-empty", "-qm", "Initial")
            git("push", "-q", "origin", "master")
            commands = """
                python() {
                    if [[ "$1" == update.py ]]; then "$PYTHON" "$UPDATE" "$2"
                    else echo "$*"
                    fi
                }
                bundle() { echo "$*"; }
                python3() { echo "$*"; }
            """

            def run_import(rebuild):
                output.write_text("")
                result = subprocess.check_output(
                    ["bash", "-ec", commands + commit], cwd=repo, env=env, text=True, stderr=subprocess.STDOUT
                )
                self.assertEqual(output.read_text().strip(), "source_sha=" + git("rev-parse", "origin/master"))
                self.assertEqual("exec jekyll build" in result, rebuild)
                self.assertEqual("-m pagefind" in result, rebuild)

            run_import(False)  # No changes.
            (repo / "manual").write_text("First import")
            run_import(False)
            # A push lands while the next import is building from its earlier checkout.
            git("switch", "-qc", "concurrent")
            (repo / "survey").write_text("Updated link")
            git("add", "survey")
            git("commit", "-qm", "Fix survey")
            git("push", "-q", "origin", "HEAD:master")
            git("switch", "-q", "master")
            (repo / "manual").write_text("Second import")
            run_import(True)
            self.assertEqual((repo / "survey").read_text(), "Updated link")
            self.assertEqual((repo / "manual").read_text(), "Second import")
