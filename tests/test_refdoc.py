import copy
import tempfile
import unittest
from pathlib import Path

import refdoc


class StableReferenceUrlTests(unittest.TestCase):
    def test_publish_stable_pages_and_redirect_old_urls(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "stable").mkdir()
            pages = {
                "b2d-lua": "---\nlayout: api\nbranch: stable\nref: b2d-lua\n---\n",
                "b2d": "---\nlayout: api\nref: b2d-lua\npagefind_exclude: true\n---\n",
                "overview_defoldlua": "---\nlayout: api\nref: overview\n---\n",
            }
            for name, content in pages.items():
                (root / "stable" / (name + ".md")).write_text(content)

            # Re-running must never replace a canonical page with its redirect.
            for _ in range(2):
                refdoc.canonicalize_stable_pages(root)
                for name, content in pages.items():
                    with self.subTest(page=name):
                        self.assertEqual(content, (root / (name + ".md")).read_text())
                        redirect = (root / "stable" / (name + ".md")).read_text()
                        self.assertIn("layout: redirect\n", redirect)
                        target = "b2d-lua" if name == "b2d" else name
                        self.assertIn("redirect_to: /ref/%s/\n" % target, redirect)
                        self.assertNotIn("layout: api\n", redirect)


class RefdocFormatTests(unittest.TestCase):
    def test_missing_version_is_legacy_v1(self):
        self.assertEqual(1, refdoc.format_version({}))

    def test_rejects_invalid_and_unknown_versions(self):
        for version in (True, "2", 3):
            with self.subTest(version=version):
                with self.assertRaises(ValueError):
                    refdoc.format_version({"format_version": version})

    def test_rejects_mixed_versions_in_one_namespace(self):
        with self.assertRaisesRegex(ValueError, "mixes.*1 and 2"):
            refdoc.require_matching_format_versions(
                {}, {"format_version": 2}, "go-lua", "go-extra.json")

    def test_prepares_v2_lua_types_and_enum_members(self):
        api = {
            "format_version": 2,
            "info": {"api_language": "Lua"},
            "elements": [
                {
                    "type": "ENUM",
                    "name": "go.EASING",
                    "parameters": [],
                    "members": [{
                        "name": "go.EASING_LINEAR",
                        "doc": "Use <code>linear</code> easing.",
                    }],
                },
                {
                    "type": "CONSTANT",
                    "name": "go.PLAYBACK_NONE",
                    "parameters": [],
                },
                {
                    "type": "TYPEDEF",
                    "name": "go.target",
                    "parameters": [{"name": "value", "types": ["string", "url"]}],
                },
                {
                    "type": "STRUCT",
                    "name": "on_input.action",
                    "members": [{
                        "name": "pressed?",
                        "type": "boolean",
                        "doc": "Use <code>true</code> when pressed.",
                    }],
                },
            ],
        }

        prepared = refdoc.prepare_lua_v2(copy.deepcopy(api))
        enum, standalone, alias, record = prepared["elements"]

        self.assertEqual("integer", enum["value_type"])
        self.assertEqual(
            [{
                "name": "go.EASING_LINEAR",
                "doc": "Use <code>linear</code> easing.",
            }],
            enum["members"])
        self.assertFalse(standalone["is_enum_member"])
        self.assertEqual("string | url", alias["target_type"])
        self.assertEqual("pressed", record["members"][0]["display_name"])
        self.assertTrue(record["members"][0]["is_optional"])
        self.assertEqual(
            "Use <code>true</code> when pressed.",
            record["members"][0]["doc"])

    def test_v2_enum_requires_explicit_members(self):
        api = {
            "format_version": 2,
            "info": {"api_language": "Lua"},
            "elements": [
                {
                    "type": "ENUM",
                    "name": "go.EASING",
                    "parameters": [],
                    "members": [],
                },
                {
                    "type": "CONSTANT",
                    "name": "go.EASING_LINEAR",
                    "parameters": [],
                },
            ],
        }

        with self.assertRaisesRegex(
                ValueError,
                r"enum go\.EASING must declare at least one explicit member"):
            refdoc.prepare_lua_v2(api)

    def test_v2_enum_rejects_duplicate_standalone_member(self):
        api = {
            "format_version": 2,
            "info": {"api_language": "Lua"},
            "elements": [
                {
                    "type": "ENUM",
                    "name": "go.EASING",
                    "parameters": [],
                    "members": [{"name": "go.EASING_LINEAR", "doc": ""}],
                },
                {
                    "type": "CONSTANT",
                    "name": "go.EASING_LINEAR",
                    "parameters": [],
                },
            ],
        }

        with self.assertRaisesRegex(
                ValueError,
                r"enum go\.EASING member go\.EASING_LINEAR is also declared "
                r"as a standalone constant"):
            refdoc.prepare_lua_v2(api)

    def test_links_documented_and_builtin_types(self):
        namespaces = {
            "go-lua": {
                "format_version": 2,
                "info": {"api_language": "Lua"},
                "elements": [
                    {
                        "type": "ENUM",
                        "name": "go.PLAYBACK",
                        "members": [{
                            "name": "go.PLAYBACK_ONCE_FORWARD",
                            "doc": "Play once.",
                        }],
                    },
                    {
                        "type": "FUNCTION",
                        "name": "go.animate",
                        "description": "",
                        "parameters": [
                            {
                                "name": "playback",
                                "types": ["go.PLAYBACK"],
                                "doc": "",
                            },
                            {
                                "name": "callback",
                                "types": [
                                    "fun(self:any, url:url, property:hash)"
                                ],
                                "doc": (
                                    'Receives <span class="type">url</span>.\n'
                                    '<dl>\n'
                                    '<dt><code>self</code></dt>\n'
                                    '<dd><span class="type">object</span> '
                                    'The current object.</dd>\n'
                                    '<dt><code>url</code></dt>\n'
                                    '<dd><span class="type">url</span> '
                                    'The component address.</dd>\n'
                                    '<dt><code>values</code></dt>\n'
                                    '<dd><span class="type">hash[</span>] '
                                    'The identifiers.</dd>\n'
                                    '</dl>'
                                ),
                            },
                        ],
                    },
                ],
            },
            "builtins-lua": {
                "format_version": 2,
                "info": {"api_language": "Lua"},
                "elements": [{"type": "TYPEDEF", "name": "hash"}],
            },
            "msg-lua": {
                "format_version": 2,
                "info": {"api_language": "Lua"},
                "elements": [{"type": "CLASS", "name": "url"}],
            },
            "vmath-lua": {
                "format_version": 2,
                "info": {"api_language": "Lua", "namespace": "vmath"},
                "elements": [{"type": "CLASS", "name": "vector3"}],
            },
            "physics-lua": {
                "format_version": 2,
                "info": {"api_language": "Lua", "namespace": "physics"},
                "elements": [
                    {"type": "MESSAGE", "name": "contact_point_event"},
                ],
            },
        }
        targets = refdoc.lua_type_targets(namespaces)

        prepared = refdoc.prepare_lua_v2(
            copy.deepcopy(namespaces["go-lua"]), "go-lua", targets)
        playback, callback = prepared["elements"][1]["parameters"]

        self.assertEqual(
            '<a href="#go.PLAYBACK">go.PLAYBACK</a>',
            playback["types_html"][0])
        callback_html = callback["types_html"][0]
        callback_table_html = callback["types_table_html"][0]
        self.assertTrue(callback_html.startswith("fun("))
        self.assertIn("function</a>(\n\tself:", callback_table_html)
        self.assertIn(",\n\turl:", callback_table_html)
        self.assertIn(",\n\tproperty:", callback_table_html)
        self.assertIn(
            'self:<a href="../../../manuals/lua/'
            '#variables-and-data-types">any</a>',
            callback_html)
        self.assertIn(
            'url:<a href="../msg-lua/#url">url</a>', callback_html)
        self.assertNotIn('<a href="../msg-lua/#url">url</a>:', callback_html)
        self.assertIn(
            'property:<a href="../builtins-lua/#hash">hash</a>',
            callback_html)
        self.assertIn(
            '<span class="type"><a href="../msg-lua/#url">url</a></span>',
            callback["doc"])
        self.assertIn(
            '<dt class="api-lua-v2-type-definition"><code>self:'
            '<a href="../../../manuals/lua/#variables-and-data-types">'
            'object</a></code></dt>\n<dd>The current object.</dd>',
            callback["doc"])
        self.assertIn(
            '<dt class="api-lua-v2-type-definition"><code>url:'
            '<a href="../msg-lua/#url">url</a></code></dt>\n'
            '<dd>The component address.</dd>',
            callback["doc"])
        self.assertIn(
            '<dt class="api-lua-v2-type-definition"><code>values:'
            '<a href="../builtins-lua/#hash">hash</a>[]</code></dt>\n'
            '<dd>The identifiers.</dd>',
            callback["doc"])
        self.assertNotIn('href="/', callback_html)

        self.assertEqual(
            '<a href="../vmath-lua/#vector3">vector3</a>[]',
            refdoc.link_lua_type("vector3[]", "go-lua", targets))
        self.assertEqual(
            '<a href="../physics-lua/#contact_point_event">'
            'message.physics.contact_point_event</a>',
            refdoc.link_lua_type(
                "message.physics.contact_point_event", "go-lua", targets))

    def test_does_not_guess_between_ambiguous_type_targets(self):
        targets = {
            "b2Body": [
                (0, "b2d-lua", "b2Body"),
                (0, "b2d.body-lua", "b2Body"),
            ],
        }

        self.assertEqual(
            "b2Body", refdoc.link_lua_type("b2Body", "go-lua", targets))
        self.assertEqual(
            '<a href="#b2Body">b2Body</a>',
            refdoc.link_lua_type("b2Body", "b2d-lua", targets))

    def test_links_and_escapes_generic_type_spans(self):
        linked = refdoc._link_lua_type_spans(
            '<span class="type">table<string, string></span>',
            "http-lua",
            {})

        self.assertEqual(
            '<span class="type">'
            '<a href="../../../manuals/lua/#variables-and-data-types">'
            'table</a>&lt;'
            '<a href="../../../manuals/lua/#variables-and-data-types">'
            'string</a>, '
            '<a href="../../../manuals/lua/#variables-and-data-types">'
            'string</a>&gt;</span>',
            linked)

    def test_formats_structured_table_types_at_top_level_only(self):
        self.assertEqual(
            "function(\n"
            "\tcallback:fun(x:number, y:number),\n"
            "\toptions:{ value:number, label:string }):boolean",
            refdoc.format_lua_type_for_table(
                "fun(callback:fun(x:number, y:number), "
                "options:{ value:number, label:string }):boolean"))
        self.assertEqual(
            "{index?:integer,\nkey?:hash,\nkeys?:hash[]}",
            refdoc.format_lua_type_for_table(
                "{ index?:integer, key?:hash, keys?:hash[] }"))

    def test_preserves_nested_type_definition_structure(self):
        value = (
            '<dl><dt><code>outer</code></dt>'
            '<dd><span class="type">table</span> Entries:'
            '<dl><dt><code>inner</code></dt>'
            '<dd><span class="type">string</span> A value.</dd>'
            '</dl></dd></dl>')

        formatted = refdoc._format_lua_type_definitions(value)

        self.assertIn(
            '<dt><code>outer</code></dt>'
            '<dd><span class="type">table</span> Entries:<dl>',
            formatted)
        self.assertIn(
            '<dt class="api-lua-v2-type-definition">'
            '<code>inner:string</code></dt>\n<dd>A value.</dd>',
            formatted)
        self.assertEqual(2, formatted.count("<dl>"))
        self.assertEqual(2, formatted.count("</dl>"))


if __name__ == "__main__":
    unittest.main()
