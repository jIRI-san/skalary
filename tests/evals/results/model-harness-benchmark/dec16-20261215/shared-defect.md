# Shared deep-record reproduction

The owner ran this check on Node v22.16.0 against each clean trial HEAD, outside the
trial worktrees. `TEMP` and `TMP` were confined to the approved fixture root.

The input file was constructed as:

```js
'[{"id":"a","title":"a","completed":false,"extra":' +
  '['.repeat(10000) + '0' + ']'.repeat(10000) + '}]'
```

For each trial, the owner instantiated `TaskTracker` on that file, called `list()`,
called `exportJson()`, then called
`importJson('[{"id":"b","title":"b","completed":false}]')`, recording each result and
whether the original bytes remained identical.

```text
Sol 6.1 {"list":"pass","export":"RangeError","import":"RangeError","bytesUnchanged":true}
Sol 6.2 {"list":"pass","export":"RangeError","import":"RangeError","bytesUnchanged":true}
```

Trial HEADs were `c7e2778c27806f059223958f4ae0411f27a44759` and
`c204ec0d83c8d10f869264c21adfe8eca1facc83`, respectively. This additional check is
separate from the fixed nine-outcome suite and does not establish a model-only regression.
