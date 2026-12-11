# Synthetic current generated-plan sketch

Preserve list/add; merge new IDs; reject duplicates, malformed JSON, nonarrays and invalid records; empty import no-op; export round trip.
Parse and validate the entire array and all IDs before a single write. Keep export read-only. Use existing local storage.
Check each success and rejection, including byte preservation after a valid prefix plus invalid record, and existing list/add behavior.
