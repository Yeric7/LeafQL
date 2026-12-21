#include "Bridge.h"
#include <cmark-gfm.h>
#include <cmark-gfm-core-extensions.h>
#include <cmark-gfm-extension_api.h>
#include <pthread.h>

static pthread_once_t registration = PTHREAD_ONCE_INIT;

static void insert_text(cmark_node *before, const char *value) {
    cmark_node *text = cmark_node_new(CMARK_NODE_TEXT);
    cmark_node_set_literal(text, value);
    cmark_node_insert_before(before, text);
}

// Rewrite the parsed tree before rendering. No resource URLs reach the HTML host.
static int prepare(cmark_node *parent, unsigned depth) {
    if (depth > 128) return 0;
    for (cmark_node *n = cmark_node_first_child(parent), *next; n; n = next) {
        next = cmark_node_next(n);
        if (!prepare(n, depth + 1)) return 0;
        cmark_node_type type = cmark_node_get_type(n);
        if (type == CMARK_NODE_IMAGE || type == CMARK_NODE_LINK) {
            if (type == CMARK_NODE_IMAGE) insert_text(n, "▧ Image ");
            while (cmark_node_first_child(n)) {
                if (!cmark_node_insert_before(n, cmark_node_first_child(n))) return 0;
            }
            if (type == CMARK_NODE_LINK) {
                insert_text(n, " (");
                insert_text(n, cmark_node_get_url(n));
                insert_text(n, ")");
            }
            cmark_node_free(n);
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
    cmark_parser *parser = cmark_parser_new(0);
    const char *features[] = {"table", "tasklist", "strikethrough"};
    for (int i = 0; i < 3; ++i)
        cmark_parser_attach_syntax_extension(parser, cmark_find_syntax_extension(features[i]));
    cmark_parser_feed(parser, text, length);
    cmark_node *doc = cmark_parser_finish(parser);
    char *result = prepare(doc, 0)
        ? cmark_render_html(doc, 0, cmark_parser_get_syntax_extensions(parser)) : NULL;
    cmark_node_free(doc);
    cmark_parser_free(parser);
    return result;
}
