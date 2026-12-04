import { htmlMultiThemes } from "@lumis-sh/lumis/formatters";
import plaintext from "@lumis-sh/lumis/langs/plaintext";
import latte from "@lumis-sh/themes/catppuccin_latte";
import macchiato from "@lumis-sh/themes/catppuccin_macchiato";
import lumis from "@lumis-sh/vite";
import bash from "@lumis-sh/wasm-bash";
import elixir from "@lumis-sh/wasm-elixir";
import html from "@lumis-sh/wasm-html";
import json from "@lumis-sh/wasm-json";
import markdown from "@lumis-sh/wasm-markdown";
import xml from "@lumis-sh/wasm-xml";

/**
 * Build-time syntax highlighting with Lumis.
 *
 * Code blocks are written as `<pre><code class="language-LANG">` holding plain
 * (HTML-escaped) source, and `@lumis-sh/vite` highlights them in place, keeping
 * every attribute written on either element. With `inlineCode`, it also
 * highlights a `<code data-language="LANG">` (or `class="language-LANG"`) outside
 * a `<pre>`. The formatter's `preAttrs` don't reach inline code, so an inline
 * snippet sets `background-color: transparent` on its own `<code>`.
 * Everything runs in Node during dev and build, so the browser downloads no
 * highlighter and no parsers — it only ever receives finished HTML.
 *
 * Themes are emitted as `light-dark()` values, which follows the site's
 * `prefers-color-scheme` dark mode without any JavaScript.
 */
const THEMES = { light: latte, dark: macchiato };
const DEFAULT_THEME = "light-dark()";

/** The site's own chrome paints code backgrounds; Lumis appends this after the theme's. */
const TRANSPARENT = { style: "background-color: transparent;" };

/**
 * Every language the markup names, loaded before the first highlight.
 *
 * Injected grammars are not listed: Lumis loads them from the installed parser
 * packages while it highlights. That covers `comment` inside Elixir comments and
 * `css` inside HTML, each a devDependency of its own, and `markdown_inline`,
 * which `@lumis-sh/wasm-markdown` brings along. `plaintext` needs no parser.
 */
const LANGUAGES = [bash, elixir, html, json, markdown, plaintext, xml];

function formatter(language, structure) {
  return htmlMultiThemes({
    language,
    themes: THEMES,
    defaultTheme: DEFAULT_THEME,
    preAttrs: TRANSPARENT,
    structure,
  });
}

export function lumisHighlight() {
  return lumis({ languages: LANGUAGES, formatter, inlineCode: true });
}
