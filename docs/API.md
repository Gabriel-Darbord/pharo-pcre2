# API Overview

Both implementations answer the same public objects, so everything below works whichever one is loaded. [Backends.md](Backends.md) says how one is chosen, what the Pharo backend does not do, and which facilities below are FFI-only. A feature outside the core needs its baseline group, which [GettingStarted.md](GettingStarted.md#install) lists.

## Creating Matchers

```smalltalk
'pattern' asPerlCompatibleRegex.
'pattern' asPerlCompatibleRegexIgnoringCase.
'pattern' asPerlCompatibleRegexWithOptions: PCRE2 caseless | PCRE2 multiline.
```

Use `PCRE2Compiler` when you need JIT settings or compile-context knobs.

```smalltalk
compiler := PCRE2Compiler new.
compiler addOptions: PCRE2 multiline.
compiler context newline: PCRE2 newlineAnyCRLF.
matcher := compiler compile: '^value'.
```

## Matching

- `matches:` checks that the whole subject matches.
- `matchesPrefix:` checks that a prefix matches.
- `search:` checks whether a match exists anywhere.
- `find:` answers the matched text or `nil`.
- `findMatch:` answers a `PCRE2Match` or `nil`.
- `findAll:` answers all matched texts.
- `matchesIn:do:` and `matchesIn:collect:` enumerate matched texts.
- `matchingRangesIn:` answers 1-based Pharo character ranges.

`PCRE2Match` keeps enough data to query captures after matching:

```smalltalk
match groupAt: 0.
match groupNamed: 'name'.
match groupsByName.
match offsetsAt: 1.
match mark.
match isComplete.
match isPartial.
match matchDataSize.
match heapframesSize.
```

## Rx Compatibility

A matcher answers the whole public protocol of Pharo's own `RxMatcher`, so code written against
`Regex-Core` runs unchanged once its matcher comes from here. Beyond the messages listed above:

- `matchesStream:`, `matchesStreamPrefix:` and `searchStream:` match a positionable stream, leaving
  it just after the match.
- `matchesOnStream:`, `matchesOnStream:do:` and `matchesOnStream:collect:` enumerate a stream.
- `copyStream:to:replacingMatchesWith:` and `copyStream:to:translatingMatchesUsing:` copy a stream
  onto a write stream, rewriting each match.
- `subexpression:`, `subexpressions:`, `subexpressionCount`, `subBeginning:` and `subEnd:` report on
  the last match attempt, counting the whole match as subexpression 1. Positions are 0-based
  character positions, and the end is exclusive.
- `lastResult`, `lastChar` and `supportsSubexpressions` round out the protocol.

```smalltalk
| regex stream |
regex := '\w+' asPerlCompatibleRegex.
stream := 'one two' readStream.
regex searchStream: stream.
regex subexpression: 1.  "'one'"
stream position.         "3"
```

Three differences are worth knowing. The stream messages read what is left of the stream rather than
matching incrementally, so the stream must be positionable. PCRE2 keeps only the last match of a
subexpression, so `subexpressions:`, `subBeginning:` and `subEnd:` answer at most one element where
Rx answers one per repetition, and they answer an `Array` rather than an `OrderedCollection`. A
group that did not take part answers `nil` and an empty collection, where Rx reports a neighbouring
group's marker.

## UTF-16 and UTF-32

`PCRE2UTF16Compiler` and `PCRE2UTF32Compiler` compile and match at PCRE2's wider code-unit widths. Their matchers support the same high-level surfaces as UTF-8: captures, ranges, splitting, substitution, DFA matching, runtime and static callouts, tracing, and compile/match contexts. Offsets are native PCRE2 code-unit offsets; prepared input translates them back to Pharo character ranges when needed.

Subjects and patterns can both be prepared from bytes:

```smalltalk
bytes asPCRE2UTF16Input.              "native-endian UTF-16"
bytes asPCRE2UTF16LittleEndianInput.
bytes asPCRE2UTF16BigEndianInput.
bytes asPCRE2UTF16InputDetectingBOM.  "strip a BOM when present"
bytes asPCRE2UTF16InputWithBOM.       "require a BOM"

bytes asPCRE2UTF32Input.              "native-endian UTF-32"
bytes asPCRE2UTF32LittleEndianInput.
bytes asPCRE2UTF32BigEndianInput.
bytes asPCRE2UTF32InputDetectingBOM.  "strip a BOM when present"
bytes asPCRE2UTF32InputWithBOM.       "require a BOM"
```

A prepared pattern must have the code-unit width of its compiler:

```smalltalk
pattern := patternBytes asPCRE2UTF16LittleEndianInput.
matcher := PCRE2UTF16Compiler new compile: pattern.
```

## Splitting and Substitution

A matcher can split by reporting the ranges that should be kept:

```smalltalk
subject := 'a,b;c'.
parts := OrderedCollection new.
'[,;]+' asPerlCompatibleRegex
  split: subject
  indicesDo: [ :start :end |
    parts add: (subject copyFrom: start to: end) ].
```

Pharo's `splitOn:` also works with a PCRE2 matcher:

```smalltalk
'a,b;c' splitOn: '[,;]+' asPerlCompatibleRegex.
```

Substitution follows PCRE2 replacement rules by default:

```smalltalk
'(\w+)=(\d+)' asPerlCompatibleRegex
  substituteAll: 'x=1 y=2'
  with: '$1: $2'.
```

Use `withLiteral:` when the replacement text should not be parsed as a substitution expression. `substituteUsingMatch:with:` can reuse an already computed `PCRE2Match` for the first replacement.

Substitution callouts can inspect or reject processed replacements. Substitution case callouts can override case conversion for replacement escapes such as `\U`, `\L`, `\u`, and `\l`.

```smalltalk
'\w+' asPerlCompatibleRegex
  substituteAll: 'one two'
  with: '\U$0'
  options: PCRE2 substituteExtended
  caseCallout: [ :event | event inputText reversed ].
```

## Pattern Conversion

PCRE2 can convert glob, POSIX basic, and POSIX extended patterns into PCRE2 pattern strings. Call the helper for the code-unit width you want:

```smalltalk
LibPCRE2UTF8 convertGlob: '*.st'.
LibPCRE2UTF8 convertPOSIXBasic: 'a\{2\}'.
LibPCRE2UTF8 convertPOSIXExtended: 'a(b|c)+'.
```

The result is a regular pattern string, so compile it with the usual API:

```smalltalk
matcher := (LibPCRE2UTF8 convertGlob: '*.st') asPerlCompatibleRegex.
matcher matches: 'Package.st'.
```

Use `LibPCRE2UTF8 newConvertContext` when glob conversion needs a different escape character or separator:

```smalltalk
context := LibPCRE2UTF8 newConvertContext.
context globEscape: $!.
matcher := (LibPCRE2UTF8 convertGlob: 'file!*.st' context: context) asPerlCompatibleRegex.
```

UTF-16 and UTF-32 expose the same conversion helpers:

```smalltalk
pattern := LibPCRE2UTF16 convertGlob: '*é'.
matcher := PCRE2UTF16Compiler new compile: pattern.

pattern := LibPCRE2UTF32 convertPOSIXExtended: 'a(b|c)+'.
matcher := PCRE2UTF32Compiler new compile: pattern.
```

## Partial and DFA Matching

Partial matching is useful when a subject may be incomplete, such as while reading a buffer.

```smalltalk
matcher findSoftPartialMatch: subject.
matcher findHardPartialMatch: subject.
```

DFA matching exposes PCRE2's alternative-matching mode. It can return several alternatives for the same start position, for example `caterpillar`, `cater`, and `cat` when the pattern allows all three.

```smalltalk
matcher dfaMatch: subject.
matcher dfaMatches: subject workspaceSize: 100.
```

## Contexts, JIT, and Diagnostics

Compile contexts expose PCRE2 compile-time knobs such as newline policy, pattern-length limits, variable-lookbehind limits, parenthesis nesting limits, and optimization directives. Match contexts expose runtime limits, callout installation, and advanced JIT stack assignment.

```smalltalk
compiler := PCRE2Compiler new.
compiler context useNewlineAnyCRLF.
matcher := compiler compile: '^value$'.

matcher context matchLimit: 10000.
matcher context heapLimit: 1024.
```

Compile contexts can also use low-character tables built from the current process locale. PCRE2 uses these tables for character codes below 256, including locale-sensitive class and caseless behavior.

```smalltalk
tables := LibPCRE2UTF8 newCharacterTables.

compiler := PCRE2Compiler new.
compiler context characterTables: tables.
matcher := compiler compile: '\w+'.
```

The compile context keeps `tables` alive while it is attached. Use `copyWithCharacterTables` when a compiled matcher should own a private copy of the native tables.

```smalltalk
portableMatcher := matcher copyWithCharacterTables.
```

UTF-16 and UTF-32 use the same API through `LibPCRE2UTF16 newCharacterTables` and `LibPCRE2UTF32 newCharacterTables`.

JIT is requested through the matcher or compiler. Explicit JIT stacks are an advanced PCRE2 feature for very large or complex JIT-compiled patterns. Keep one non-nil stack to sequential matches in one thread; concurrent or nested matches need separate stacks.

```smalltalk
matcher compileJIT.
stack := PCRE2JITStack default.
matcher context jitStack: stack.
matcher context clearJITStack.
```

`PCRE2Match>>matchDataSize` and `PCRE2Match>>heapframesSize` answer native memory diagnostics from PCRE2. The values are cached before persistent matches release their native match-data handle.

## Callouts

PCRE2 callouts let a block observe or influence matching. Explicit callouts come from the pattern; automatic callouts can be added temporarily for tracing and debugging.

```smalltalk
events := OrderedCollection new.
'(?C1)\w+' asPerlCompatibleRegex
  find: 'word'
  calloutsDo: [ :event |
    events add: event.
    0 ].
```

The block receives a `PCRE2CalloutEvent`, and its answer decides what the match does next:

| Answer | Effect |
| --- | --- |
| 0, or anything that is not an integer | The match continues. |
| A positive integer | The match fails at this point and backtracks. |
| `PCRE2 errorNoMatch` | The match ends, and finds nothing. DFA matching with a C library older than 10.50 fails at this start only, and tries the next one. |
| `PCRE2 errorCalloutMax` or lower | The match ends with a `PCRE2MatchError` for that code. |
| Any other negative integer | Reserved by PCRE2: the match ends with the error of `PCRE2 errorCallout`. |

Substitution callouts are available on substitution variants ending in `calloutsDo:`. The block receives a `PCRE2SubstitutionCalloutEvent`.

## Tracing and Debugging

The `Trace` group records a match as a trace:

```smalltalk
trace := matcher traceMatch: subject.
trace steps.
trace match.
```

The `Tools` group adds a debugger built on it, which [GettingStarted.md](GettingStarted.md#debug-a-pattern) shows how to open.
