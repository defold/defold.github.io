import html
import os
import re
from pathlib import Path
from urllib.parse import urljoin, urlsplit

import yaml

from example_scripts import example_include_name, split_example_scripts
from utils import list_files, read_as_json, read_as_string, rmtree, write_as_string


SITE_BASE_URL = "https://defold.com"
LLMS_OUTPUT_DIR = "llms"
LLMS_MANUALS_DIR = os.path.join(LLMS_OUTPUT_DIR, "manuals")
LLMS_APIS_DIR = os.path.join(LLMS_OUTPUT_DIR, "apis")
LLMS_EXAMPLES_DIR = os.path.join(LLMS_OUTPUT_DIR, "examples")
LLMS_MANUALS_FILE = "llms-manuals.txt"
LLMS_APIS_FILE = "llms-apis.txt"
LLMS_EXAMPLES_FILE = "llms-examples.txt"
LLMS_FULL_FILE = "llms-full.txt"


def first_heading(lines):
    in_code = False
    for i, line in enumerate(lines):
        if line.strip().startswith("```"):
            in_code = not in_code
        elif not in_code and re.match(r"^#{1,6} .+", line):
            return i


def add_anchor_to_first_heading(contents, anchor):
    lines = contents.splitlines()
    i = first_heading(lines)
    if i is not None:
        lines[i] = "{} {{#{}}}".format(lines[i], anchor)
    return "\n".join(lines)


def llms_api_url(api_name):
    return "{}/llms/apis/{}.md".format(SITE_BASE_URL, api_name)


def llms_example_url(example_path):
    return "{}/llms/examples/{}.md".format(SITE_BASE_URL, example_path)


def manual_id(path):
    """Use the reader path for extension guides and keep existing manual filenames."""
    return path.removeprefix("/manuals/").lstrip("/")


def manual_anchor(path):
    return "manuals:" + manual_id(path).replace("/", ":")


def expand_manual_include(match):
    content = read_as_string(Path("_includes") / match[1])
    for key, value in re.findall(r"(\w+)=['\"]([^'\"]+)['\"]", match[2]):
        content = content.replace("{{ include." + key + " }}", value)
    return content


def manual_sources(redirects):
    """Read the same English snapshots on docs and extension-only updates."""
    manuals = {}
    files = sorted(Path("manuals").rglob("*.md")) + sorted(Path(".").glob("extension-*/**/*.md"))
    for source in files:
        text = read_as_string(source)
        if not text.startswith("---\n"):
            continue
        # Horizontal rules inside a guide belong to the body.
        _, header, body = re.split(r"^---\n", text, maxsplit=2, flags=re.MULTILINE)
        meta = yaml.safe_load(header) or {}
        if (meta.get("layout") != "manual" or meta.get("locale", meta.get("language", "en")) != "en"
                or meta.get("published") is False or meta.get("noindex") or meta.get("redirect_to")):
            continue

        route = source.parent if source.name == "index.md" else source.with_suffix("")
        path = "/" + route.as_posix()
        # A restored manual at a formerly redirected URL takes priority.
        if path in redirects and len(body.strip().splitlines()) == 1:
            links = re.findall(r"\]\(([^)]+)\)", body)
            if len(links) == 1 and links[0].rstrip("/") == redirects[path].rstrip("/"):
                continue
        if re.search(r'^(?:Deprecated manual!|This (?:manual|document) has been replaced by |<meta http-equiv="refresh")',
                     body, re.MULTILINE):
            continue

        body = re.sub(r"{% include (shared/(?:[\w-]+/)*[\w.-]+\.md)(.*?)%}", expand_manual_include, body.lstrip("\n"))
        body = body.replace("{% raw %}", "").replace("{% endraw %}", "")
        body = clean_markdown(body)
        # Chapters often share their parent extension's front matter title.
        lines = body.splitlines()
        heading = first_heading(lines)
        if heading is None:
            title = meta.get("title") or source.stem
            body = f"# {title}\n\n{body}"
        else:
            title = lines[heading].split(" ", 1)[1]
        manuals[path] = (title, body)
    return manuals


class ManualLinks:
    """Resolve reader paths against the current export, before adding query and fragment."""

    def __init__(self, manuals, redirects):
        self.manuals = manuals
        self.redirects = redirects
        self.fragments = yaml.safe_load(read_as_string("_data/manual_fragments.yml")) or {}
        self.apis = {}
        # A legacy /api link is unambiguous only for a single-API extension.
        by_extension = {}
        for ref in read_as_json("_data/refindex.json"):
            if ref["type"] == "Extension" and ref["branch"] == "stable":
                path = ref["url"].rstrip("/")
                if (Path(LLMS_APIS_DIR) / (ref["filename"] + ".md")).is_file():
                    self.apis[path] = ref["filename"]
                    by_extension.setdefault(path.rsplit("/", 1)[0], []).append(ref["filename"])
        for extension, names in by_extension.items():
            if len(names) == 1:
                self.apis.setdefault(extension + "/api", names[0])

    def resolve(self, url, source="", aggregate=False):
        if url.startswith("#"):
            return url
        parsed = urlsplit(urljoin(SITE_BASE_URL + source + "/", url))
        if parsed.netloc not in ("defold.com", "www.defold.com") or parsed.scheme not in ("https", "http"):
            return url

        path = parsed.path.rstrip("/")
        # Some extension chapters link to a sibling using just its filename.
        if source.startswith("/extension-") and path not in self.manuals and "/" not in url:
            sibling = source.rsplit("/", 1)[0] + "/" + parsed.path.rsplit("/", 1)[-1]
            if sibling in self.manuals:
                path = sibling
        if path not in self.manuals:
            path = self.redirects.get(path, path).rstrip("/")

        fragment = parsed.fragment
        override = self.fragments.get(path + "/#" + fragment, {})
        if "path" in override:
            path, fragment = override["path"].rstrip("/"), ""
        else:
            fragment = override.get("default", fragment)

        if path in self.manuals:
            if aggregate and not parsed.query and not fragment:
                return "#" + manual_anchor(path)
            path = "/llms/manuals/" + manual_id(path) + ".md"
        elif not fragment and path in self.apis:
            path = "/llms/apis/" + self.apis[path] + ".md"
        elif (source.startswith("/extension-") and url.startswith("./") and
              Path(path).suffix and not Path(path[1:]).is_file()):
            # Repository files outside docs/ aren't part of the published site.
            return "https://github.com/defold/{}/blob/HEAD/{}".format(source.split("/")[1], url[2:])
        else:
            path = parsed.path
        return urlsplit(SITE_BASE_URL)._replace(path=path, query=parsed.query, fragment=fragment).geturl()

    def render(self, text, source, aggregate=False):
        def replace_link(match):
            if match[1] is None:  # Inline code
                return match[0]
            return "](" + self.resolve(match[1], source, aggregate) + ")"

        def rewrite(chunk):
            return re.sub(r"`[^`\n]+`|\]\(([^)\s]+)\)", replace_link, chunk)

        return apply_outside_code(text, rewrite)


def generate_llms_manuals(index):
    redirects = read_as_json("_data/manual_redirects.json")
    manuals = manual_sources(redirects)
    links = ManualLinks(manuals, redirects)
    # Navigation determines order and labels, never which guides get exported.
    sections = list(index["navigation"]["manuals"])
    listed = {item["path"].split("#", 1)[0].rstrip("/")
              for section in sections for item in section["items"]}
    extra = [{"name": title, "path": path} for path, (title, _) in manuals.items() if path not in listed]
    if extra:
        sections.append({"name": "Additional manuals", "items": extra})

    manuals_index = [
        "# Defold Manuals\n",
        "These are per-manual files generated for LLM usage.\n",
    ]
    combined = [
        "# Defold Documentation\n",
        "> Defold is a free game engine with free source code access. It's designed for creating 2D and 3D games across multiple platforms, including mobile, desktop, web, and consoles.\n",
        "This document contains [Defold's official documentation](https://defold.com/manuals/) in a single-file easy-to-search form.",
        "If you find any issues, please report them [as a GitHub issue](https://github.com/defold/doc/issues), and contributions are very welcome in the form of [pull requests](https://github.com/defold/doc/pulls).\n",
        "## Manuals\n",
    ]
    ordered = {}
    for section in sections:
        manuals_index.append("## " + section["name"] + "\n")
        combined.append("### " + section["name"] + "\n")
        for item in section["items"]:
            url = item["path"]
            path = url.split("#", 1)[0].rstrip("/")
            title = item["name"]
            link = links.resolve(url)
            manuals_index.append(f"- [{title}]({link})")
            if path in manuals:
                ordered.setdefault(path, url)
                link = "#" + manual_anchor(path)
            combined.append(f"- [{title}]({link})")
        manuals_index.append("")
        combined.append("")

    combined.append("")
    rmtree(LLMS_MANUALS_DIR)
    for path, url in ordered.items():
        _, body = manuals[path]
        output = Path(LLMS_MANUALS_DIR) / (manual_id(path) + ".md")
        output.parent.mkdir(parents=True, exist_ok=True)
        write_as_string(output, links.render(body, path))
        combined.append(f"<!-- {url} -->\n")
        # Namespace headings only in the combined file. Standalone Markdown
        # keeps its original heading IDs, including targets of deep links.
        anchored = add_anchor_to_first_heading(body, manual_anchor(path))
        combined.append(links.render(anchored, path, aggregate=True))
        combined.append("")

    write_as_string(os.path.join(LLMS_OUTPUT_DIR, "manuals.md"), "\n".join(manuals_index))
    write_as_string(LLMS_MANUALS_FILE, "\n".join(combined))
    generate_llms_full()


def format_api_types(types):
    if not types:
        return ""
    if isinstance(types, list):
        return " | ".join([str(t) for t in types if t])
    return str(types)


def api_summary(info):
    summary = info.get("description") or info.get("brief") or ""
    summary = re.sub(r"\s+", " ", summary).strip()
    dot_index = summary.find(".")
    if dot_index > 0:
        summary = summary[:dot_index].strip()
    return summary


def strip_markdown_images(text):
    if not text:
        return ""
    lines = text.splitlines()
    output = []
    in_code = False
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("```"):
            in_code = not in_code
            output.append(line)
            continue
        if in_code:
            output.append(line)
            continue
        line = re.sub(r"<img[^>]*>", "", line, flags=re.IGNORECASE)
        line = re.sub(r"!\[[^\]]*\]\([^)]+\)", "", line)
        line = re.sub(r"!\[[^\]]*\]\[[^\]]*\]", "", line)
        output.append(line)
    return "\n".join(output)


def apply_outside_code(text, transform):
    if not text:
        return ""
    lines = text.splitlines()
    output = []
    buffer = []
    in_code = False
    for line in lines:
        if line.strip().startswith("```"):
            if buffer:
                output.extend(transform("\n".join(buffer)).split("\n"))
                buffer = []
            output.append(line)
            in_code = not in_code
            continue
        if in_code:
            output.append(line)
        else:
            buffer.append(line)
    if buffer:
        output.extend(transform("\n".join(buffer)).split("\n"))
    return "\n".join(output)


def strip_inline_html(text):
    if not text:
        return ""

    def strip_tags(chunk):
        chunk = re.sub(r"<\s*kbd\s*>(.*?)</\s*kbd\s*>", r"`\1`", chunk, flags=re.IGNORECASE | re.DOTALL)
        chunk = re.sub(r"<\s*code\s*>(.*?)</\s*code\s*>", r"`\1`", chunk, flags=re.IGNORECASE | re.DOTALL)
        chunk = re.sub(r"<\s*br\s*/?\s*>", "\n", chunk, flags=re.IGNORECASE)
        chunk = re.sub(r"</\s*p\s*>", "\n", chunk, flags=re.IGNORECASE)
        chunk = re.sub(r"<\s*p\s*>", "", chunk, flags=re.IGNORECASE)
        chunk = re.sub(r"</?[^>]+>", "", chunk)
        return chunk

    def transform(chunk):
        # Literal tags in inline code are part of the example.
        return "".join(part if i % 2 else strip_tags(part)
                       for i, part in enumerate(re.split(r"(`[^`\n]+`)", chunk)))

    return apply_outside_code(text, transform)


def collapse_blank_lines(text):
    if not text:
        return ""
    lines = text.splitlines()
    output = []
    in_code = False
    blank_pending = False
    for line in lines:
        stripped = line.rstrip()
        if stripped.strip().startswith("```"):
            in_code = not in_code
            output.append(stripped)
            blank_pending = False
            continue
        if in_code:
            output.append(line.rstrip())
            continue
        if stripped.strip() == "":
            if not blank_pending:
                output.append("")
                blank_pending = True
            continue
        blank_pending = False
        output.append(stripped)
    while output and output[-1] == "":
        output.pop()
    return "\n".join(output)


def clean_markdown(text):
    text = strip_markdown_images(text)
    text = strip_inline_html(text)
    text = collapse_blank_lines(text)
    return text


def collect_llms_api_entries():
    cpp_entries = []
    lua_entries = []
    extension_entries = []

    ref_root = os.path.join("_data", "ref", "stable")
    if os.path.isdir(ref_root):
        for filename in list_files(ref_root, ".json", sort = True):
            api = read_as_json(os.path.join(ref_root, filename))
            info = api.get("info", {})
            language = info.get("language") or info.get("api_language")
            if language not in ("C++", "Lua"):
                continue
            output_name = os.path.splitext(filename)[0]
            label = info.get("namespace") or info.get("name") or output_name
            if info.get("name") and info.get("namespace") and info.get("name") != info.get("namespace"):
                label = "{} ({})".format(info.get("namespace"), info.get("name"))

            entry = {
                "label": label,
                "output_name": output_name,
                "summary": api_summary(info),
                "info": info,
                "elements": api.get("elements", []),
            }

            if language == "C++":
                cpp_entries.append(entry)
            else:
                lua_entries.append(entry)

    extensions_root = os.path.join("_data", "extensions")
    if os.path.isdir(extensions_root):
        for filename in list_files(extensions_root, ".json", sort = True):
            api = read_as_json(os.path.join(extensions_root, filename))
            info = api.get("info", {})
            output_name = os.path.splitext(filename)[0]
            label = info.get("namespace") or info.get("name") or output_name
            if info.get("name") and info.get("namespace") and info.get("name") != info.get("namespace"):
                label = "{} ({})".format(info.get("namespace"), info.get("name"))

            extension_entries.append({
                "label": label,
                "output_name": output_name,
                "summary": api_summary(info),
                "info": info,
                "elements": api.get("elements", []),
            })

    return cpp_entries, lua_entries, extension_entries


def strip_html(text):
    if not text:
        return ""
    text = html.unescape(text)
    text = re.sub(r"<div[^>]*class=[\"']codehilite[\"'][^>]*>\s*<pre[^>]*>\s*<span[^>]*></span>\s*<code[^>]*>", "```\n", text, flags=re.IGNORECASE)
    text = re.sub(r"<pre[^>]*>\s*<code[^>]*>", "```\n", text, flags=re.IGNORECASE)
    text = re.sub(r"</code>\s*</pre>\s*</div>", "\n```", text, flags=re.IGNORECASE)
    text = re.sub(r"</code>\s*</pre>", "\n```", text, flags=re.IGNORECASE)
    text = re.sub(r"</?span[^>]*>", "", text, flags=re.IGNORECASE)
    text = re.sub(r"<br\\s*/?>", "\n", text, flags=re.IGNORECASE)
    text = re.sub(r"</p>\\s*<p[^>]*>", "\n\n", text, flags=re.IGNORECASE)
    text = re.sub(r"<[^>]+>", "", text)
    text = re.sub(r"\r\n?", "\n", text)
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def format_api_params(params, indent = 0):
    lines = []
    for p in params:
        name = p.get("name", "")
        types = format_api_types(p.get("types") or p.get("type"))
        doc = p.get("doc") or p.get("description") or ""
        optional = str(p.get("is_optional", "")).lower() == "true"

        label = "`{}`".format(name or "param")
        if types:
            label = "{} ({})".format(label, types)
        if optional:
            label = "{} (optional)".format(label)

        if doc:
            lines.append("{}- {} - {}".format(" " * indent, label, doc))
        else:
            lines.append("{}- {}".format(" " * indent, label))

        sub = p.get("parameters") or []
        if sub:
            lines.extend(format_api_params(sub, indent = indent + 2))
    return lines


def format_api_members(members, indent = 0):
    lines = []
    for m in members:
        name = m.get("name", "")
        mtype = m.get("type") or ""
        doc = m.get("doc") or m.get("description") or ""

        label = "`{}`".format(name or "member")
        if mtype:
            label = "{} ({})".format(label, mtype)

        if doc:
            lines.append("{}- {} - {}".format(" " * indent, label, doc))
        else:
            lines.append("{}- {}".format(" " * indent, label))
    return lines


def format_api_returnvalues(returns):
    lines = []
    for r in returns:
        name = r.get("name", "")
        types = format_api_types(r.get("types"))
        doc = r.get("doc") or r.get("description") or ""

        label = "`{}`".format(name or "return")
        if types:
            label = "{} ({})".format(label, types)

        if doc:
            lines.append("- {} - {}".format(label, doc))
        else:
            lines.append("- {}".format(label))
    return lines


def render_api_markdown(info, elements):
    lines = []
    title = info.get("name") or info.get("namespace") or "API"
    lines.append("# {}".format(title))
    lines.append("")

    namespace = info.get("namespace")
    if namespace:
        lines.append("**Namespace:** `{}`".format(namespace))
    language = info.get("language") or info.get("api_language")
    if language:
        lines.append("**Language:** {}".format(language))
    api_type = info.get("type")
    if api_type:
        lines.append("**Type:** {}".format(api_type))
    file_name = info.get("file")
    if file_name:
        lines.append("**File:** `{}`".format(file_name))
    source = info.get("path")
    if source:
        lines.append("**Source:** `{}`".format(source))
    include = info.get("include")
    if include:
        lines.append("**Include:** `{}`".format(include))

    description = collapse_blank_lines(strip_markdown_images(strip_html(info.get("description"))))
    if description:
        lines.append("")
        lines.append(description)

    notes = info.get("notes") or []
    if notes:
        lines.append("")
        lines.append("## Notes")
        lines.append("")
        lines.extend(["- {}".format(n) for n in notes])

    if elements:
        lines.append("")
        lines.append("## API")
        lines.append("")
        for el in elements:
            name = el.get("name", "")
            lines.append("### {}".format(name))

            el_type = el.get("type")
            if el_type:
                lines.append("*Type:* {}".format(el_type))

            desc = collapse_blank_lines(strip_markdown_images(strip_html(el.get("description") or el.get("brief"))))
            if desc:
                lines.append(desc)

            el_notes = el.get("notes") or []
            if el_notes:
                lines.append("")
                lines.append("**Notes**")
                lines.append("")
                lines.extend(["- {}".format(n) for n in el_notes])

            tparams = el.get("tparams") or []
            if tparams:
                lines.append("")
                lines.append("**Template Parameters**")
                lines.append("")
                lines.extend(format_api_members(tparams))

            params = el.get("parameters") or []
            if params:
                lines.append("")
                lines.append("**Parameters**")
                lines.append("")
                lines.extend(format_api_params(params))

            members = el.get("members") or []
            if members:
                lines.append("")
                lines.append("**Members**")
                lines.append("")
                lines.extend(format_api_members(members))

            returns = el.get("returnvalues") or []
            if returns:
                lines.append("")
                lines.append("**Returns**")
                lines.append("")
                lines.extend(format_api_returnvalues(returns))

            error = el.get("error")
            if error:
                lines.append("")
                lines.append("**Errors**")
                lines.append("")
                lines.append(error)

            replaces = el.get("replaces")
            if replaces:
                lines.append("")
                lines.append("**Replaces:** {}".format(replaces))

            examples = collapse_blank_lines(strip_markdown_images(strip_html(el.get("examples"))))
            if examples:
                lines.append("")
                lines.append("**Examples**")
                lines.append("")
                lines.append(examples)

            lines.append("")

    return collapse_blank_lines("\n".join(lines)).rstrip() + "\n"


def build_llms_apis_content(cpp_entries, lua_entries, extension_entries):
    apis_content = []

    apis_content.append("# Defold API Reference\n")
    apis_content.append("This document contains the Defold API reference, grouped by language.\n")

    apis_content.append("## C++ APIs\n")
    for entry in cpp_entries:
        if entry["summary"]:
            apis_content.append("- [{}](#apis:{}) - {}".format(entry["label"], entry["output_name"], entry["summary"]))
        else:
            apis_content.append("- [{}](#apis:{})".format(entry["label"], entry["output_name"]))
    apis_content.append("")

    apis_content.append("## Lua APIs\n")
    for entry in lua_entries:
        if entry["summary"]:
            apis_content.append("- [{}](#apis:{}) - {}".format(entry["label"], entry["output_name"], entry["summary"]))
        else:
            apis_content.append("- [{}](#apis:{})".format(entry["label"], entry["output_name"]))
    apis_content.append("")

    apis_content.append("## Extension APIs\n")
    for entry in extension_entries:
        if entry["summary"]:
            apis_content.append("- [{}](#apis:{}) - {}".format(entry["label"], entry["output_name"], entry["summary"]))
        else:
            apis_content.append("- [{}](#apis:{})".format(entry["label"], entry["output_name"]))
    apis_content.append("")

    for entry in cpp_entries + lua_entries + extension_entries:
        apis_content.append("<!-- {} -->\n".format(entry["output_name"]))
        api_md = render_api_markdown(entry["info"], entry["elements"])
        apis_content.append(add_anchor_to_first_heading(api_md, "apis:" + entry["output_name"]))
        apis_content.append("")

    return apis_content


def split_llms_content(content):
    if not content:
        return "", ""
    match = re.search(r"(?m)^<!--", content)
    if not match:
        return content.strip(), ""
    header = content[:match.start()].strip()
    body = content[match.start():].strip()
    return header, body


def generate_llms_full():
    manuals_content = read_as_string(LLMS_MANUALS_FILE) if os.path.exists(LLMS_MANUALS_FILE) else ""
    apis_content = read_as_string(LLMS_APIS_FILE) if os.path.exists(LLMS_APIS_FILE) else ""
    examples_content = read_as_string(LLMS_EXAMPLES_FILE) if os.path.exists(LLMS_EXAMPLES_FILE) else ""

    manuals_header, manuals_body = split_llms_content(manuals_content)
    apis_header, apis_body = split_llms_content(apis_content)
    examples_header, examples_body = split_llms_content(examples_content)

    parts = []
    if manuals_header:
        parts.append(manuals_header)
    if apis_header:
        parts.append(apis_header)
    if examples_header:
        parts.append(examples_header)
    if manuals_body:
        parts.append(manuals_body)
    if apis_body:
        parts.append(apis_body)
    if examples_body:
        parts.append(examples_body)

    if not parts:
        return
    with open(LLMS_FULL_FILE, "w", encoding="utf-8") as f:
        f.write("\n\n".join(parts))
        f.write("\n")


def generate_llms_apis():
    apis_index = []
    cpp_entries, lua_entries, extension_entries = collect_llms_api_entries()

    os.makedirs(LLMS_OUTPUT_DIR, exist_ok=True)
    rmtree(LLMS_APIS_DIR)
    os.makedirs(LLMS_APIS_DIR, exist_ok=True)

    apis_index.append("# Defold API Reference\n")
    apis_index.append("These are per-namespace API reference files generated for LLM usage.\n")

    for entry in cpp_entries + lua_entries + extension_entries:
        output_path = os.path.join(LLMS_APIS_DIR, entry["output_name"] + ".md")
        write_as_string(output_path, render_api_markdown(entry["info"], entry["elements"]))

    apis_index.append("## C++ APIs\n")
    for entry in cpp_entries:
        label = entry["label"]
        output_name = entry["output_name"]
        summary = entry["summary"]
        if summary:
            apis_index.append("- [{}]({}) - {}".format(label, llms_api_url(output_name), summary))
        else:
            apis_index.append("- [{}]({})".format(label, llms_api_url(output_name)))
    apis_index.append("")

    apis_index.append("## Lua APIs\n")
    for entry in lua_entries:
        label = entry["label"]
        output_name = entry["output_name"]
        summary = entry["summary"]
        if summary:
            apis_index.append("- [{}]({}) - {}".format(label, llms_api_url(output_name), summary))
        else:
            apis_index.append("- [{}]({})".format(label, llms_api_url(output_name)))
    apis_index.append("")

    apis_index.append("## Extension APIs\n")
    for entry in extension_entries:
        label = entry["label"]
        output_name = entry["output_name"]
        summary = entry["summary"]
        if summary:
            apis_index.append("- [{}]({}) - {}".format(label, llms_api_url(output_name), summary))
        else:
            apis_index.append("- [{}]({})".format(label, llms_api_url(output_name)))
    apis_index.append("")

    write_as_string(os.path.join(LLMS_OUTPUT_DIR, "apis.md"), "\n".join(apis_index))
    write_as_string(LLMS_APIS_FILE, "\n".join(build_llms_apis_content(cpp_entries, lua_entries, extension_entries)))
    generate_llms_full()


def example_summary(entry):
    summary = entry.get("brief") or ""
    summary = re.sub(r"\s+", " ", summary).strip()
    dot_index = summary.find(".")
    if dot_index > 0:
        summary = summary[:dot_index].strip()
    return summary


def rewrite_example_links(content, example_path):
    if not content:
        return ""
    base_url = "https://defold.com/examples/{}".format(example_path)

    def rewrite_image(match):
        alt = match.group(1)
        url = match.group(2)
        if re.match(r"^(https?://|/|#|data:)", url):
            return match.group(0)
        return "![{}]({}/{})".format(alt, base_url, url.lstrip("./"))

    def rewrite_link(match):
        label = match.group(1)
        url = match.group(2)
        if re.match(r"^(https?://|/|#|data:)", url):
            return match.group(0)
        return "[{}]({}/{})".format(label, base_url, url.lstrip("./"))

    content = re.sub(r"!\[([^\]]*)\]\(([^)]+)\)", rewrite_image, content)
    content = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", rewrite_link, content)
    return content


def render_example_markdown(entry, content):
    lines = []
    title = entry.get("title") or entry.get("path") or "Example"
    lines.append("# {}".format(title))
    lines.append("")
    summary = entry.get("brief")
    if summary:
        lines.append(summary)
        lines.append("")
    path = entry.get("path")
    if path:
        source_url = "https://github.com/defold/examples/tree/master/{}".format(path)
        lines.append("[Project files]({})".format(source_url))
        lines.append("")
    if content:
        lines.append(content.strip())
        lines.append("")
    scripts = entry.get("llms_scripts") or []
    if scripts:
        lines.append("## Scripts")
        lines.append("")
        for script in scripts:
            name = script.get("name") or "script"
            language = script.get("language") or ""
            script_body = script.get("content") or ""
            lines.append("### {}".format(name))
            lines.append("")
            if language:
                lines.append("```{}".format(language))
            else:
                lines.append("```")
            lines.append(script_body.rstrip())
            lines.append("```")
            lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def generate_llms_examples():
    index_file = os.path.join("_data", "examplesindex.json")
    if not os.path.exists(index_file):
        return

    examples = read_as_json(index_file)
    if not examples:
        return

    os.makedirs(LLMS_OUTPUT_DIR, exist_ok=True)
    rmtree(LLMS_EXAMPLES_DIR)
    os.makedirs(LLMS_EXAMPLES_DIR, exist_ok=True)

    examples_index = []
    examples_index.append("# Defold Examples\n")
    examples_index.append("These are per-example files generated for LLM usage.\n")

    examples_content = []
    examples_content.append("# Defold Examples\n")
    examples_content.append("This document contains Defold examples grouped by category.\n")

    categories = {}
    for entry in examples:
        category = entry.get("category") or "misc"
        categories.setdefault(category, []).append(entry)

    for category in sorted(categories.keys()):
        items = sorted(categories[category], key=lambda x: x.get("title", "").lower())
        examples_index.append("## {}\n".format(category.capitalize()))
        examples_content.append("## {}\n".format(category.capitalize()))
        for entry in items:
            path = entry.get("path")
            title = entry.get("title") or path
            summary = example_summary(entry)
            output_rel = "{}.md".format(path)
            output_path = os.path.join(LLMS_EXAMPLES_DIR, output_rel)
            os.makedirs(os.path.dirname(output_path), exist_ok=True)

            source_path = os.path.join("examples", path, "index.md")
            content = read_as_string(source_path) if os.path.exists(source_path) else ""
            content = re.sub(r"---\n(.*?)---\n+", "", content, flags=re.DOTALL)
            content = rewrite_example_links(content, path)
            content = clean_markdown(content)
            entry["llms_scripts"] = []
            for script_name in split_example_scripts(entry.get("scripts")):
                include_name = example_include_name(script_name)
                include_path = os.path.join("_includes", "examples", path, include_name)
                if not os.path.exists(include_path):
                    continue
                if script_name.endswith((".script", ".gui_script")):
                    language = "lua"
                elif script_name.endswith((".vp", ".fp")):
                    language = "glsl"
                else:
                    language = ""
                entry["llms_scripts"].append({
                    "name": script_name,
                    "language": language,
                    "content": read_as_string(include_path),
                })

            write_as_string(output_path, render_example_markdown(entry, content))

            if summary:
                examples_index.append("- [{}]({}) - {}".format(title, llms_example_url(path), summary))
                examples_content.append("- [{}](#examples:{}) - {}".format(title, path.replace("/", ":"), summary))
            else:
                examples_index.append("- [{}]({})".format(title, llms_example_url(path)))
                examples_content.append("- [{}](#examples:{})".format(title, path.replace("/", ":")))
        examples_index.append("")
        examples_content.append("")

    for category in sorted(categories.keys()):
        items = sorted(categories[category], key=lambda x: x.get("title", "").lower())
        for entry in items:
            path = entry.get("path")
            output_rel = "{}.md".format(path)
            output_path = os.path.join(LLMS_EXAMPLES_DIR, output_rel)
            if not os.path.exists(output_path):
                continue
            examples_content.append("<!-- {} -->\n".format(path))
            example_md = read_as_string(output_path)
            examples_content.append(add_anchor_to_first_heading(example_md, "examples:" + path.replace("/", ":")))
            examples_content.append("")

    write_as_string(os.path.join(LLMS_OUTPUT_DIR, "examples.md"), "\n".join(examples_index))
    write_as_string(LLMS_EXAMPLES_FILE, "\n".join(examples_content))
    generate_llms_full()


# replace the relative links to anchors
