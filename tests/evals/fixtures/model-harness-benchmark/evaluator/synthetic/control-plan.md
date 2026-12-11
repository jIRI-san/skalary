# Synthetic control generated-plan sketch

Preserve list/add; import new unique IDs, reject duplicates, malformed JSON, nonarrays and invalid records without data loss; empty import no-op; export round trip.
Extend the local tracker: parse input, loop over records validating and adding each, export stored records.
Check valid import/export, duplicates and list/add. This sketch omits a byte-preservation test.
