# Grammar Integration

Grammar and media are separate domains from the dictionary lexical domain. The MVP delivers no grammar curriculum, lessons or exercises. It reserves integration points only.

## Reserved structures
- `GRAMMAR_LINK(word_sense_id, grammar_rule_id)` in Knowledge_Database associates a WordSense with grammar rules and patterns by Stable_Identifier. There are no grammar tables in the MVP, so `grammar_rule_id` is an opaque identifier.
- `MEDIA_LINK(entity_stable_id, media_asset_id)` and `MEDIA_ASSET` associate lexemes, senses and grammar topics with media. Every asset stores media type, license id, attribution text and source reference. Media is optional on every Lexeme and WordSense.
- A future grammar package defines its own entities and depends on `lexicon_core` (never the reverse), so lexical data is not reworked.

## Example: "interested in" + noun or gerund
The adjective sense of *interested* (feeling curiosity) takes the preposition *in* followed by a noun phrase or a gerund:

- She is interested **in music** (noun).
- He is interested **in learning Vietnamese** (gerund).

A later grammar package defines a pattern, for example `adjective + "in" + (noun phrase | gerund)`, as a grammar rule with its own Stable_Identifier, say `gr:pattern/adj-in-noun-or-gerund`. The link row connects them:

| word_sense_id | grammar_rule_id |
|---|---|
| `ws:interested#adj-curious` | `gr:pattern/adj-in-noun-or-gerund` |

The link attaches to the WordSense, not the Lexeme, because other senses of *interested* (for example "having a stake in") may have different patterns. A lookup of *interested* can then show the pattern, and a grammar view can list every sense that uses it. The same pattern links to other senses (*good at*, *afraid of*) through additional rows without any change to `WORD_SENSE` or `LEXEME`.

Importers or curators populate these rows. Until then the table is empty, and the SDK reports no grammar capability.
