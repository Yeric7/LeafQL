#include "Bridge.h"
#include <cmark-gfm.h>
#include <cmark-gfm-core-extensions.h>
#include <cmark-gfm-extension_api.h>
#include <pthread.h>
#include <string.h>
#include <strings.h>

static pthread_once_t registration = PTHREAD_ONCE_INIT;

// Only fixed markup goes into the wrapper. cmark escapes all document text.
static cmark_node *span_before(cmark_node *node, const char *opening) {
    cmark_node *span = cmark_node_new(CMARK_NODE_CUSTOM_INLINE);
    cmark_node_set_on_enter(span, opening);
    cmark_node_set_on_exit(span, "</span>");
    if (cmark_node_insert_before(node, span)) return span;
    cmark_node_free(span);
    return NULL;
}

static void append_text(cmark_node *parent, const char *value) {
    cmark_node *text = cmark_node_new(CMARK_NODE_TEXT);
    cmark_node_set_literal(text, value);
    cmark_node_append_child(parent, text);
}

static int web_url(const char *url) {
    return !strncasecmp(url, "https://", 8) || !strncasecmp(url, "http://", 7);
}

static int format_reference(cmark_node *node, int image, int inside_reference) {
    const char *url = image ? "" : cmark_node_get_url(node);
    cmark_node *first = cmark_node_first_child(node);
    // cmark handles attribute escaping. Keep other schemes and file paths inert.
    if (!inside_reference && (url[0] == '#' || web_url(url))) {
        if (web_url(url)) cmark_node_set_title(node, url);
        if (!first) append_text(node, url);
        return 1;
    }
    int repeated = first && !cmark_node_next(first) &&
        cmark_node_get_type(first) == CMARK_NODE_TEXT &&
        !strcmp(cmark_node_get_literal(first), url);
    cmark_node *label = span_before(node, image ? "<span class=\"image\">" : "<span class=\"link\">");
    if (!label) return 0;
    if (image) append_text(label, first ? "▧  " : "▧  Image");
    if (!image && !first) append_text(label, *url ? url : "Link");
    while (cmark_node_first_child(node)) {
        if (!cmark_node_append_child(label, cmark_node_first_child(node))) return 0;
    }
    // An image becomes a caption with an optional user-activated web link.
    // Inside a linked image the enclosing link always owns the destination.
    if (image && !inside_reference && web_url(cmark_node_get_url(node))) {
        cmark_node *link = cmark_node_new(CMARK_NODE_LINK);
        cmark_node_set_url(link, cmark_node_get_url(node));
        cmark_node_set_title(link, cmark_node_get_url(node));
        if (!cmark_node_insert_before(label, link)) { cmark_node_free(link); return 0; }
        if (!cmark_node_append_child(link, label)) return 0;
    }
    if (first && *url && !repeated) {
        cmark_node *destination = span_before(node, "<span class=\"destination\">");
        if (!destination) return 0;
        append_text(destination, " (");
        append_text(destination, url);
        append_text(destination, ")");
    }
    cmark_node_free(node);
    return 1;
}

// Rewrite the parsed tree before rendering. No resource URLs reach the HTML host.
static int prepare(cmark_node *parent, unsigned depth, int inside_reference) {
    if (depth > 128) return 0;
    for (cmark_node *n = cmark_node_first_child(parent), *next; n; n = next) {
        next = cmark_node_next(n);
        cmark_node_type type = cmark_node_get_type(n);
        int reference = type == CMARK_NODE_IMAGE || type == CMARK_NODE_LINK;
        if (!prepare(n, depth + 1, inside_reference || reference)) return 0;
        if (reference) {
            if (!format_reference(n, type == CMARK_NODE_IMAGE, inside_reference)) return 0;
        } else if (type == CMARK_NODE_HTML_INLINE || type == CMARK_NODE_HTML_BLOCK) {
            cmark_node *literal = cmark_node_new(type == CMARK_NODE_HTML_BLOCK
                                                ? CMARK_NODE_CODE_BLOCK : CMARK_NODE_TEXT);
            cmark_node_set_literal(literal, cmark_node_get_literal(n));
            if (!cmark_node_replace(n, literal)) { cmark_node_free(literal); return 0; }
            cmark_node_free(n);
        }
    }
    return 1;
}

char *leaf_render(const char *text, size_t length) {
    pthread_once(&registration, cmark_gfm_core_extensions_ensure_registered);
    cmark_parser *parser = cmark_parser_new(CMARK_OPT_FOOTNOTES);
    const char *features[] = {"table", "tasklist", "strikethrough", "autolink"};
    for (int i = 0; i < (int)(sizeof features / sizeof features[0]); ++i)
        cmark_parser_attach_syntax_extension(parser, cmark_find_syntax_extension(features[i]));
    cmark_parser_feed(parser, text, length);
    cmark_node *doc = cmark_parser_finish(parser);
    char *result = prepare(doc, 0, 0)
        ? cmark_render_html(doc, 0, cmark_parser_get_syntax_extensions(parser)) : NULL;
    cmark_node_free(doc);
    cmark_parser_free(parser);
    return result;
}
