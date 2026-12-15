"
Behavior that must come out the same whichever backend compiled the pattern. Every test runs once per backend, so a disagreement names the backend that disagreed instead of hiding behind the other one.

Coexistence of the two backends in one image belongs in PCRE2BackendIntegrationTest, and agreement that depends on the code-unit width in PCRE2BackendWidthParityTest.
"
Class {
	#name : 'PCRE2BackendParityTest',
	#superclass : 'ParametrizedTestCase',
	#instVars : [
		'backend'
	],
	#category : 'PCRE2-BackendIntegration-Tests',
	#package : 'PCRE2-BackendIntegration-Tests'
}

{ #category : 'building suites' }
PCRE2BackendParityTest class >> testParameters [

	^ ParametrizedTestMatrix new
		  forSelector: #backend addOptions: {
				  PCRE2CompilerFFIBackend.
				  PCRE2CompilerPharoBackend };
		  yourself
]

{ #category : 'private' }
PCRE2BackendParityTest >> anchorsItsOwnStart: pattern [
	"Whether the compiled pattern reports that it can only match in one place."

	^ (((self compile: pattern) info: PCRE2 infoAllOptions) bitAnd: PCRE2 anchored) ~= 0
]

{ #category : 'accessing' }
PCRE2BackendParityTest >> backend: aBackendClass [

	backend := aBackendClass
]

{ #category : 'private' }
PCRE2BackendParityTest >> byteOrderMark [

	^ (Character value: 16rFEFF) asString
]

{ #category : 'private' }
PCRE2BackendParityTest >> compile: pattern [

	^ PCRE2Compiler new
		  backend: backend;
		  compile: pattern
]

{ #category : 'private' }
PCRE2BackendParityTest >> dfaMatch: pattern in: subject options: matchOptions [
	"The offsets of every DFA match, longest first, or nil."

	| matcher data |
	matcher := self compile: pattern.
	matcher addOptions: matchOptions.
	data := matcher
		        dfaMatchBytes: subject asByteArray
		        from: 1
		        to: subject size
		        workspaceSize: 1000
		        ovectorSize: 10.
	^ data ifNotNil: [ (data offsets first: data resultCode * 2) asArray ]
]

{ #category : 'private' }
PCRE2BackendParityTest >> dfaResultOf: pattern in: bytes options: matchOptions [
	"The result code of one DFA match, with the offsets of every match it lists or of the partial one."

	| matcher data |
	matcher := self compile: pattern.
	matcher options: matchOptions.
	data := matcher
		        dfaMatchBytes: bytes
		        from: 1
		        to: bytes size
		        workspaceSize: 1000
		        ovectorSize: 10.
	^ data ifNil: [ { PCRE2 errorNoMatch } ] ifNotNil: [ { data resultCode } , (data offsets first: (data resultCode max: 1) * 2) asArray ]
]

{ #category : 'private' }
PCRE2BackendParityTest >> eventsOf: pattern options: options in: subject [
	"What each callout reports while the pattern is matched without the C JIT: its number, the length of the next item, the start of the match, the current position and the flags."

	| matcher events |
	matcher := PCRE2Compiler new
		           backend: backend;
		           options: options;
		           compile: pattern.
	matcher addOptions: PCRE2 noJIT.
	events := OrderedCollection new.
	matcher findMatch: subject calloutsDo: [ :event |
			events add: {
					event number.
					event nextItemLength.
					event startMatch.
					event currentPosition.
					event flags }.
			0 ].
	^ events asArray
]

{ #category : 'private' }
PCRE2BackendParityTest >> matchInvalidUTF: pattern in: bytes [
	"The offsets of the first match over possibly malformed subject bytes, or nil."

	| matcher data rc |
	matcher := PCRE2Compiler new
		           backend: backend;
		           options: PCRE2 matchInvalidUTF;
		           compile: pattern.
	data := matcher newMatchData.
	rc := matcher
		      matchBytes: bytes
		      from: 1
		      to: bytes size
		      into: data.
	^ rc > 0 ifTrue: [ (data offsets first: rc * 2) asArray ]
]

{ #category : 'private' }
PCRE2BackendParityTest >> offsetsOf: pattern in: subject [
	"The offsets of the first match, group by group, or an empty collection when there is none."

	| matcher data rc |
	matcher := self compile: pattern.
	data := matcher newMatchData.
	rc := matcher
		      matchBytes: subject asByteArray
		      from: 1
		      to: subject size
		      into: data.
	^ rc > 0
		  ifTrue: [ (data offsets first: rc * 2) asArray ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'private' }
PCRE2BackendParityTest >> partialMatch: pattern in: bytes options: matchOptions [
	"The result code and the first two offsets of one match attempt under partial matching."

	| matcher data rc |
	matcher := PCRE2Compiler new
		           backend: backend;
		           compile: pattern.
	data := matcher newMatchData.
	rc := matcher
		      matchBytes: bytes
		      from: 1
		      to: bytes size
		      options: matchOptions
		      into: data.
	^ {
		  rc.
		  (data offsets first: 2) asArray }
]

{ #category : 'private' }
PCRE2BackendParityTest >> resumeDFA: pattern after: first in: second from: start [
	"Match the end of a first chunk partially, then go on from start in a second one. Answer the result code with the offsets."

	| matcher data workspace rc |
	matcher := self compile: pattern.
	data := matcher newMatchDataWithOvectorSize: 10.
	workspace := ByteArray new: 4000.
	matcher options: PCRE2 partialHard.
	self
		assert: (matcher
				 dfaMatch: first
				 from: 0
				 to: first size
				 matchData: data
				 workspace: workspace
				 size: 1000)
		equals: PCRE2 errorPartial.
	matcher options: PCRE2 dfaRestart.
	rc := matcher
		      dfaMatch: second
		      from: start
		      to: second size
		      matchData: data
		      workspace: workspace
		      size: 1000.
	^ { rc } , (data offsets first: (rc max: 0) * 2) asArray
]

{ #category : 'private' }
PCRE2BackendParityTest >> skipBefore: aVersion [
	"Skip on a C library older than this {major. minor} version. The Pharo backend follows one version, whichever library is there."

	| installed |
	backend = PCRE2CompilerFFIBackend ifFalse: [ ^ self ].
	installed := LibPCRE2 version.
	(installed first > aVersion first or: [ installed first = aVersion first and: [ installed second >= aVersion second ] ])
		ifFalse: [ self skip ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testAnchoringIsNotOneOfTheStartOptimizations [
	"Turning the start optimizations off stops PCRE2 looking for the characters a match can begin with, but a pattern that can only match in one place is still anchored."

	| matcher |
	matcher := PCRE2Compiler new
		           backend: backend;
		           options: PCRE2 noStartOptimize;
		           compile: '^abc'.
	self assert: ((matcher info: PCRE2 infoAllOptions) bitAnd: PCRE2 anchored) ~= 0
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testAutomaticCalloutsGiveWayToAWrittenOne [
	"A callout written before an item, or before the end of the pattern, stands for the automatic one there."

	self skipBefore: #( 10 50 ).
	#( #( 'a(?C1)b' #( 255 1 255 ) ) #( 'a(?C1)' #( 255 1 ) ) #( '(a(?C1))|b(?C2)' #( 255 255 1 255 255 2 ) ) ) do: [ :case |
			| matcher |
			matcher := PCRE2Compiler new
				           backend: backend;
				           options: PCRE2 autoCallout;
				           compile: case first.
			self assert: (matcher calloutSites collect: [ :site | site number ]) asArray equals: case second ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testByteOrderMarkInReplacementAndCalloutStrings [

	| text matcher events |
	text := self byteOrderMark.
	self assert: ((self compile: 'a') substitute: 'a' with: text) equals: text.
	matcher := self compile: '(?C"' , text , '")a'.
	self assert: matcher calloutSites first string equals: text.
	events := OrderedCollection new.
	self assert: (matcher matches: 'a' calloutsDo: [ :event |
				 events add: event.
				 0 ]).
	self assert: events first string equals: text
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testByteOrderMarkMatchesAsRegexData [

	| text subject match |
	text := self byteOrderMark.
	subject := 'a' , text , 'b'.
	match := (self compile: text) findMatch: subject.
	self assert: match readMatch equals: text.
	self assert: ((self compile: text) matchingRangesIn: subject) asArray equals: { (2 to: 2) }
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutAnswersDecideTheMatch [
	"0 goes on, a positive integer backtracks, -1 ends without a match, and any other negative integer is an error, the ones PCRE2 reserves included."

	| matches |
	matches := [ :answer | (self compile: 'a(?C1)b?') matches: 'ab' calloutsDo: [ :event | answer ] ].
	self assert: (matches value: 0).
	self assert: (matches value: nil).
	self deny: (matches value: 1).
	self deny: (matches value: PCRE2 errorNoMatch).
	{
		PCRE2 errorPartial.
		-3.
		-999 } do: [ :answer |
			self
				should: [ matches value: answer ]
				raise: PCRE2MatchError
				withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: PCRE2 errorCallout) ] ].
	self
		should: [ matches value: PCRE2 errorCalloutMax ]
		raise: PCRE2MatchError
		withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: PCRE2 errorCalloutMax) ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutFlagsMarkEveryStartAndBacktrack [
	"Every start after the first one is also a backtrack, and so is going back into a repetition. PCRE2 makes a repetition possessive where what follows cannot match what is repeated, so there is nothing to go back to."

	self assert: (self eventsOf: '(?C1)c' options: PCRE2 noStartOptimize in: 'b') equals: #( #( 1 1 0 0 1 ) #( 1 1 1 1 3 ) ).
	self assert: (self eventsOf: 'b(?C1)c' options: PCRE2 noStartOptimize in: 'bb') equals: #( #( 1 1 0 1 1 ) #( 1 1 1 2 3 ) ).
	self assert: (self eventsOf: '[ab]+(?C1)a' options: PCRE2 noStartOptimize | PCRE2 anchored in: 'abc') equals: #( #( 1 1 0 2 1 ) #( 1 1 0 1 2 ) ).
	self assert: (self eventsOf: '[ab]*(?C1)[^ab]c' options: PCRE2 noStartOptimize | PCRE2 anchored in: 'aab') equals: #( #( 1 5 0 3 1 ) )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutInANestedDFAMatchReportsItsStart [

	| matcher starts |
	matcher := self compile: 'x(?=(?C1)a)'.
	starts := OrderedCollection new.
	matcher context calloutBlock: [ :event |
			starts add: event startMatch.
			0 ].
	matcher dfaMatchBytes: 'xa' asByteArray from: 1 to: 2 workspaceSize: 1000 ovectorSize: 10.
	self assert: starts asArray equals: #( 1 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutInsideAGroupEndsTheWholeMatch [
	"A callout in a lookaround or an atomic group ends the match it is in, not that group alone."

	{
		{
			'(?!(?C1)a)(?C2)b'.
			'b'.
			PCRE2 errorNoMatch }.
		{ '(?>(?C1)a)|(?C2)a'. 'ab'. -5000 }.
		{ '(?:a(?<=a(?C1))|(?C2)a)'. 'ab'. -5000 } } do: [ :case |
			| matcher numbers find |
			matcher := self compile: case first.
			numbers := OrderedCollection new.
			find := [
				        matcher findMatch: case second calloutsDo: [ :event |
						        numbers add: event number.
						        case third ] ].
			case third = PCRE2 errorNoMatch
				ifTrue: [ self assert: find value isNil ]
				ifFalse: [ self should: find raise: PCRE2MatchError ].
			self assert: numbers asArray equals: #( 1 ) ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutStartMatchFollowsAResetMatchStart [

	| matcher starts |
	self skipBefore: #( 10 50 ).
	matcher := self compile: 'a\K(?C1)b(?C2)c'.
	matcher addOptions: PCRE2 noJIT.
	starts := OrderedCollection new.
	self
		assert: (matcher findMatch: '_abc' calloutsDo: [ :event |
					 starts add: event number -> event startMatch.
					 0 ]) offsets
		equals: #( 2 4 ).
	self assert: starts asArray equals: {
			(1 -> 2).
			(2 -> 2) }
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutsFireAlthoughACharacterClassCannotMatch [
	"PCRE2 only looks ahead for a character written as itself, and only tries a start with enough characters after it."

	self assert: (self eventsOf: '[ab]\d' options: PCRE2 autoCallout in: 'ab') equals: #( #( 255 4 0 0 1 ) #( 255 2 0 1 0 ) )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCalloutsReportTheLengthOfTheNextItem [
	"For a group that is the length of what opens it, and for a callout before one that cannot repeat, that of the assertion itself."

	{
		'(?C1)(?<=ab)*'.
		'(?C1)(?<=a)b'.
		'(?C1)(?>a)b'.
		'(?C1)(?:a)b'.
		'(?C1)\b'.
		'(?:(?C1))\b' } with: #( 4 4 3 3 2 1 ) do: [ :pattern :length |
			self assert: (self eventsOf: pattern options: PCRE2 noStartOptimize in: 'ab') first second equals: length ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCodeUnitCaptureDoesNotReadBeyondItsUTF8Slice [

	| match |
	match := (self compile: '\C') findMatch: 'é'.
	self assert: match offsets equals: #( 0 1 ).
	self should: [ match readMatch ] raise: ZnCharacterEncodingError
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testCodeUnitRunsGiveBackCodeUnits [
	"Backtracking into a repetition that began inside a character stops where the repetition did."

	| smiley accented |
	self skipBefore: #( 10 50 ).
	smiley := (Character value: 16r1F600) asString utf8Encoded.
	accented := (String new: 2 withAll: (Character value: 16rE9)) utf8Encoded.
	{
		{
			'\C+\C'.
			smiley.
			#( 0 4 ) }.
		{
			'\C\C+\C'.
			accented.
			#( 0 4 ) }.
		{
			'\A\C*?\C\z'.
			smiley.
			#( 0 4 ) }.
		{
			'\A\C[^x]?\A'.
			accented.
			#(  ) } } do: [ :case | self assert: (self offsetsOf: case first in: case second) equals: case third ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFAEndAnchoringAppliesToTheLongestMatch [

	self skipBefore: #( 10 50 ).
	self assert: (self dfaMatch: 'a|ab' in: 'ab' options: PCRE2 endAnchored) equals: #( 0 2 0 1 ).
	self assert: (self dfaMatch: 'a|ab' in: 'ab' options: PCRE2 endAnchored | PCRE2 dfaShortest) equals: #( 0 2 ).
	self assert: (self dfaMatch: 'a' in: 'aba' options: PCRE2 endAnchored | PCRE2 dfaShortest) equals: #( 2 3 ).
	self assert: (self dfaMatch: 'a' in: 'ab' options: PCRE2 endAnchored | PCRE2 dfaShortest) isNil.
	self assert: (self dfaMatch: '(?>a+)b' in: 'aab' options: PCRE2 endAnchored | PCRE2 dfaShortest) equals: #( 0 3 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFAPartialMatchInsideAGroupEndsTheMatch [
	"A group matched by itself that could have taken more text makes the whole match partial."

	#( '(?:ab){2,}+' '(?:a|ab)++' '(a+)(?1)' ) with: #( 'ababab' 'abaab' 'aaaa' ) do: [ :pattern :subject |
			self assert: (self dfaResultOf: pattern in: subject asByteArray options: PCRE2 partialSoft) equals: {
					PCRE2 errorPartial.
					0.
					subject size } ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFARefusesALookbehindOfVariableLength [

	self
		should: [ self dfaResultOf: '(?<=a{1,2})b' in: 'ab' asByteArray options: 0 ]
		raise: PCRE2MatchError
		withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: -42) ].
	self assert: (self dfaResultOf: '(?<=a|bc)b' in: 'ab' asByteArray options: 0) equals: #( 1 1 2 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFARefusesAnItemWhateverTheSubjectLacks [
	"The subjects have no digit. Finding that first must not turn the error into a failed match."

	#( '(a)\1\d' '(*sr:a)\d' 'a\Kb' ) do: [ :pattern |
			self
				should: [ self dfaResultOf: pattern in: 'aab' asByteArray options: 0 ]
				raise: PCRE2MatchError
				withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: -42) ] ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFARepetitionGivesNothingBackToAnAssertion [
	"PCRE2 makes a repetition possessive before an assertion too, except where the assertion can look at what it repeats."

	self assert: (self dfaResultOf: 'a+(?=a)' in: 'aaa' asByteArray options: 0) equals: #( 2 0 2 0 1 ).
	self assert: (self dfaResultOf: 'a*(?!b)' in: 'aab' asByteArray options: 0) equals: #( 2 0 1 0 0 ).
	self assert: (self dfaResultOf: 'a+(?=b)' in: 'aab' asByteArray options: 0) equals: #( 1 0 2 ).
	self assert: (self dfaResultOf: '^\N{0,2}\b' in: 'ab' asByteArray options: 0) equals: #( 2 0 2 0 0 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFARestartGoesOnFromTheGivenOffset [

	self assert: (self resumeDFA: 'ac' after: 'a' in: 'xxc' from: 2) equals: #( 1 2 3 ).
	self assert: (self resumeDFA: 'aa' after: 'ba' in: 'xxaab' from: 2) equals: #( 1 2 3 ).
	self assert: (self resumeDFA: '.+?' after: 'b' in: 'xx' from: 2) equals: #( 1 2 2 ).
	self assert: (self resumeDFA: 'b*' after: 'b' in: 'xxc' from: 2) equals: #( 1 2 2 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testDFAWorkspaceReuseInvalidatesOffsetsAndResumesRepetition [

	| matcher workspace data |
	matcher := PCRE2UTF8Compiler new
		           backend: backend;
		           compile: 'a+b+c'.
	workspace := ByteArray new: 400.
	data := matcher newMatchData.
	matcher options: PCRE2 partialHard.
	self
		assert: (matcher
				 dfaMatch: 'a'
				 from: 0
				 to: 1
				 matchData: data
				 workspace: workspace
				 size: 100)
		equals: PCRE2 errorPartial.
	self assert: (data offsets first: 2) equals: #( 0 1 ).
	matcher options: PCRE2 dfaRestart.
	self
		assert: (matcher
				 dfaMatch: 'bbc'
				 from: 0
				 to: 3
				 matchData: data
				 workspace: workspace
				 size: 100)
		equals: 1.
	self assert: (data offsets first: 2) equals: #( 0 3 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testHardPartialMatchWaitsForTheLineFeedAfterOneLineEnd [

	#( 'a\R' 'a\R{1}' 'a\R{1,1}' 'a\R{1}+' 'a\R{1}?' ) do: [ :pattern |
			self assert: (self dfaResultOf: pattern in: #[ 97 13 ] options: PCRE2 partialHard) equals: #( -2 0 2 ) ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testHardPartialMatchWaitsForTheLineFeedOfACRLF [

	self
		assert: (self partialMatch: 'a\R' in: #[ 97 13 ] options: PCRE2 partialHard)
		equals: {
				PCRE2 errorPartial.
				#( 0 2 ) };
		assert: (self partialMatch: 'a\R' in: #[ 97 13 ] options: PCRE2 partialSoft) equals: #( 1 #( 0 2 ) );
		assert: (self dfaResultOf: 'a\R' in: #[ 97 13 ] options: PCRE2 partialHard) equals: {
				PCRE2 errorPartial.
				0.
				2 };
		assert: (self dfaResultOf: 'a\R' in: #[ 97 13 ] options: PCRE2 partialSoft) equals: #( 1 0 2 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testInvalidUTFIsRefusedByDFAMatching [
	"Only the ordinary matching function supports PCRE2_MATCH_INVALID_UTF."

	| matcher data |
	matcher := PCRE2UTF8Compiler new
		           backend: backend;
		           options: PCRE2 matchInvalidUTF;
		           compile: 'b'.
	data := matcher newMatchData.
	self
		assert: (matcher
				 dfaMatch: #[ 97 255 98 ]
				 from: 0
				 to: 3
				 matchData: data
				 workspace: (ByteArray new: 400)
				 size: 100)
		equals: PCRE2 errorDFAInvalidUTF
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testInvalidUTFSubjectsAreMatchedFragmentByFragment [
	"With PCRE2_MATCH_INVALID_UTF the subject reads as fragments of valid UTF: an invalid sequence matches nothing, a match never crosses one, and a fragment edge is not a line edge."

	| word |
	self assert: (self matchInvalidUTF: 'b' in: #[ 97 255 98 ]) equals: #( 2 3 ).
	self assert: (self matchInvalidUTF: '[^x]+' in: #[ 97 255 98 ]) equals: #( 0 1 ).
	self assert: (self matchInvalidUTF: 'a.b' in: #[ 97 255 98 ]) isNil.
	self assert: (self matchInvalidUTF: '(?<=a)b' in: #[ 97 255 98 ]) isNil.
	word := #[ 87 79 82 68 255 87 79 82 68 ].
	self assert: (self matchInvalidUTF: '\bWORD\b' in: word) equals: #( 0 4 ).
	self assert: (self matchInvalidUTF: '^WORD' in: word) equals: #( 0 4 ).
	self assert: (self matchInvalidUTF: 'WORD\z' in: word) equals: #( 5 9 ).
	self assert: (self matchInvalidUTF: '^WORD$' in: word) isNil
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testMatchStartResetBySubroutineInALookahead [
	"\K in a group is allowed where the group stands. Called from a lookahead, it must not leave the start of the match after its end."

	self skipBefore: #( 10 47 ).
	self
		should: [ self offsetsOf: '(?=(?1))(?(DEFINE)(ab\K))' in: 'ab' ]
		raise: PCRE2MatchError
		withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: -75) ].
	self assert: (self offsetsOf: '(?=(?1))(?(DEFINE)(a\K))ab' in: 'ab') equals: #( 1 2 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testMatchesIgnoresPartialOptions [
	"A full match is never partial, and PCRE2 refuses partial matching anchored at the end, so matches: leaves the partial options out on both backends."

	| matcher |
	matcher := self compile: 'ab+'.
	matcher addOptions: PCRE2 partialHard.
	self assert: (matcher matches: 'abb').
	self deny: (matcher matches: 'a').
	matcher := self compile: 'a|ab'.
	matcher addOptions: PCRE2 partialSoft.
	self assert: (matcher matches: 'ab').
	self deny: (matcher matches: 'abc')
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testMatchesIsAnchoredAtBothEnds [
	"Both backends answer matches: with a match anchored at both ends, so a shorter alternative or a lazy quantifier that wins an unanchored search does not hide a full match."

	#( #( 'a|ab' 'ab' true ) #( 'a+?' 'aaa' true ) #( '(a|ab)(c|bcd)?' 'abc' true ) #( '\d{2,}?' '12345' true )
	   #( '(?:x|y)*?' 'xyx' true ) #( 'x*?' '' true ) #( 'a|ab' 'abc' false ) #( 'a|ab' 'xab' false ) #( 'a+?' 'aab' false )
	   #( '(?<=x)ab' 'ab' false ) ) do: [ :case |
			self
				assert: ((self compile: case first) matches: case second) == case third
				description: [ case first , ' matches: ' , case second printString ] ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testOffsetLimitBeyondTheSubjectIsRefused [

	| matcher refuses |
	self skipBefore: #( 10 50 ).
	matcher := PCRE2Compiler new
		           backend: backend;
		           options: PCRE2 useOffsetLimit;
		           compile: 'b'.
	refuses := [ :block |
		           self
			           should: block
			           raise: PCRE2MatchError
			           withExceptionDo: [ :error |
			           self assert: error messageText equals: (PCRE2 translateErrorCode: PCRE2 errorBadOffsetLimitValue) ] ].
	matcher context offsetLimit: 3.
	self assert: (matcher findMatch: 'aab') offsets equals: #( 2 3 ).
	refuses value: [ matcher findMatch: 'ab' ].
	refuses value: [
			matcher
				dfaMatchBytes: #[ 97 98 ]
				from: 1
				to: 2
				workspaceSize: 100
				ovectorSize: 2 ].
	matcher context offsetLimit: 1.
	self assert: (matcher findMatch: 'aab') isNil.
	self assert: (matcher
			 dfaMatchBytes: #[ 97 97 98 ]
			 from: 1
			 to: 3
			 workspaceSize: 100
			 ovectorSize: 2) isNil
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPartialMatchCannotBeAnchoredAtTheEnd [

	| refusal |
	refusal := PCRE2 translateErrorCode: -34.
	{ [ self partialMatch: 'a' in: 'a' asByteArray options: PCRE2 partialSoft | PCRE2 endAnchored ]. [
		self dfaResultOf: 'a' in: 'a' asByteArray options: PCRE2 partialHard | PCRE2 endAnchored ] } do: [ :match |
			self should: match raise: PCRE2MatchError withExceptionDo: [ :error | self assert: error messageText equals: refusal ] ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPartialMatchThatConsumesNothing [

	self assert: (self dfaResultOf: '(?1)(a|b)' in: #[  ] options: PCRE2 partialSoft) equals: { PCRE2 errorNoMatch }.
	self assert: (self dfaResultOf: 'b\Aa' in: 'x' asByteArray options: PCRE2 partialSoft) equals: #( -2 1 1 ).
	self assert: (self dfaResultOf: '\Za' in: #[ 13 10 ] options: PCRE2 partialHard) equals: #( -2 2 2 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPartialMatchingReportsAssertionsThatWantedMoreSubject [
	"A word boundary, and an assertion that held only because the subject ends where it does, are reasons PCRE2 answers a partial match rather than a match."

	self assert: (self partialMatch: '\bWORD\b' in: #[  ] options: PCRE2 partialSoft) equals: {
			PCRE2 errorPartial.
			#( 0 0 ) }.
	self assert: (self partialMatch: '\bWORD\b' in: #[ 87 79 82 68 ] options: PCRE2 partialHard) equals: {
			PCRE2 errorPartial.
			#( 0 4 ) }.
	self assert: (self partialMatch: 'a\b' in: #[ 97 ] options: PCRE2 partialSoft) equals: {
			1.
			#( 0 1 ) }.
	self assert: (self partialMatch: 'b$' in: #[ 97 98 10 ] options: PCRE2 partialHard) equals: {
			PCRE2 errorPartial.
			#( 1 3 ) }.
	self assert: (self partialMatch: '(?m)b$' in: #[ 97 98 10 99 100 ] options: PCRE2 partialHard) equals: {
			1.
			#( 1 2 ) }
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPatternReportsWhetherItNamesALineEnd [

	{
		('\n' -> 1).
		('[\r]a' -> 1).
		('[\x09-\x0a]' -> 1).
		('(?(DEFINE)\r)a' -> 1).
		('a' -> 0).
		('[^\n]' -> 0).
		('\s\v\R' -> 0) } do: [ :case | self assert: ((self compile: case key) info: PCRE2 infoHasCrOrLf) equals: case value ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPatternsThatCanOnlyMatchInOnePlaceAreAnchored [
	"PCRE2 anchors a pattern every branch of which starts at a fixed place and reports it among the pattern's options. A leading dot star counts only where a later attempt could not find anything the first one missed, so a backreference to what it matched, an atomic group around it, or (*PRUNE) anywhere in the pattern all rule it out."

	#( '^abc' '\Aabc' '\Gabc' '^a|^b' '(^ab)+' '(?(1)^a()|^a)+b' '(?i)^abc' '(?s).*x' '(?s).*+x' '(?(DEFINE)(a))^bc' ) do: [ :pattern |
		self assert: (self anchorsItsOwnStart: pattern) description: pattern ].
	#( 'abc' '(?m)^abc' '^a|b' '.*x' '(^ab)*' '(?s)(.*)x\1' '(?s).*(*PRUNE)x' '(?s)(?>.*)x' '(*ACCEPT:XX)^abc' ) do: [ :pattern |
		self deny: (self anchorsItsOwnStart: pattern) description: pattern ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testPossessionIsDecidedQuicklyBeforeGroupsThatMayBeLeftOut [
	"Each such group doubles the ways on from a repetition. PCRE2 stops asking after a while, and leaves the repetition as it is."

	| data |
	data := (self compile: 'a+(?:(?:b?){0,9}){0,9}')
		        dfaMatchBytes: 'aaa' asByteArray
		        from: 1
		        to: 3
		        workspaceSize: 20000
		        ovectorSize: 10.
	self assert: data resultCode equals: 3.
	self assert: (data offsets first: 6) asArray equals: #( 0 3 0 2 0 1 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testRemovedUTF8LeadBytesAreNamedFirst [
	"RFC 3629 removed the characters of five and six bytes, so their lead bytes are wrong whatever follows."

	self skipBefore: #( 10 50 ).
	{
		(#[ 248 ] -> -13).
		(#[ 88 251 127 ] -> -13).
		(#[ 252 ] -> -14).
		(#[ 88 253 127 ] -> -14) } do: [ :case |
			self
				should: [ (self compile: 'x') matchBytes: case key from: 1 to: case key size ]
				raise: PCRE2MatchError
				withExceptionDo: [ :error | self assert: error messageText equals: (PCRE2 translateErrorCode: case value) ] ]
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testRepeatedGraphemeAtTheEndIsAWholeDFAMatch [

	self assert: (self dfaResultOf: '\X?' in: 'c' asByteArray options: PCRE2 partialHard) equals: #( 1 0 1 ).
	self assert: (self dfaResultOf: '\X' in: 'c' asByteArray options: PCRE2 partialHard) equals: #( -2 0 1 )
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testSearchDoesNotStartInsideACRLF [
	"Where CRLF ends a line, a match that failed at a CR is not tried at its LF, unless the pattern names one of the two."

	| subject |
	subject := String crlf.
	#( '(*CRLF)\W\z' '(*CRLF)\s\z' '(*CRLF)[^a]\z' '(*CRLF)[^\n]\z' '(*ANYCRLF)\v\z' '(*ANY)\v\z' ) do: [ :pattern |
		self assert: (self offsetsOf: pattern in: subject) isEmpty description: pattern ].
	#( '(*LF)\W\z' '(*CRLF)[\s\n]\z' '(*CRLF)\n\z' '(*CRLF)(?:\W\z|\r\r)' '(*CRLF)[\x09-\x0a]\z' ) do: [ :pattern |
		self assert: (self offsetsOf: pattern in: subject) equals: #( 1 2 ) ].
	self assert: (self dfaResultOf: '(*CRLF)\W\z' in: subject asByteArray options: 0) equals: { PCRE2 errorNoMatch }
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testSubstituteAcceptsEveryOptionPCRE2DefinesForIt [
	"Both backends must take every option pcre2_substitute defines. copyMatchedSubject and disableRecurseloopCheck change nothing observable here, but refusing them would make a caller that sets them fail on one backend only."

	| matcher options |
	matcher := self compile: '\d+'.
	options := PCRE2 substituteGlobal | PCRE2 copyMatchedSubject | PCRE2 disableRecurseloopCheck.
	self assert: (matcher substitute: 'a1 b22 c333' with: '#' options: options) equals: 'a# b# c#'
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testSubstituteRefusesAnOptionBitPCRE2DoesNotDefine [

	| matcher undefined |
	matcher := self compile: '\d+'.
	undefined := 1 bitShift: 40.
	self should: [ matcher substitute: 'a1' with: '#' options: undefined ] raise: Error
]

{ #category : 'tests' }
PCRE2BackendParityTest >> testTheBackendsAgreeOnTheShapesAWrittenMatcherKnows [
	"The Pharo backend writes a method of its own for the shapes of pattern it knows how to write, and the engine matches the rest. One of each shape is matched here, so that what is written answers what the C library answers."

	| unset lines trailing cases |
	unset := PCRE2 unsetOffset.
	lines := String streamContents: [ :out |
			         out
				         nextPutAll: 'one';
				         lf;
				         nextPutAll: 'two' ].
	trailing := String streamContents: [ :out |
			            out
				            nextPutAll: 'one two';
				            lf ].
	cases := {
		         {
			         '(\w+)@(\w+)\.(\w+)'.
			         'mail bob@host.org here'.
			         #( 5 17 5 8 9 13 14 17 ) }.
		         {
			         '(foo|bar|baz)qux'.
			         'xxbazquxyy'.
			         #( 2 8 2 5 ) }.
		         {
			         '^(\w+)\s+(\w+)$'.
			         'hello world'.
			         #( 0 11 0 5 6 11 ) }.
		         {
			         '(?m)^(\w+)$'.
			         lines.
			         #( 0 3 0 3 ) }.
		         {
			         '\b(cat|dog)\b'.
			         'a dogs dog here'.
			         #( 7 10 7 10 ) }.
		         {
			         'a(?=bc)(\w)'.
			         'ab abc'.
			         #( 3 5 4 5 ) }.
		         {
			         '(\w+)(?!\d)x'.
			         'aa1x bbx'.
			         #( 0 4 0 3 ) }.
		         {
			         '(?>a+)ab'.
			         'aaab'.
			         #(  ) }.
		         {
			         'a+?(b+)'.
			         'aaabbb'.
			         #( 0 6 3 6 ) }.
		         {
			         '(?:ab){2,3}(c)'.
			         'abababc'.
			         #( 0 7 6 7 ) }.
		         {
			         '(x)?(y)'.
			         'zy'.
			         {
				         1.
				         2.
				         unset.
				         unset.
				         1.
				         2 } }.
		         {
			         '((a)|(b))c'.
			         'bc'.
			         {
				         0.
				         2.
				         0.
				         1.
				         unset.
				         unset.
				         0.
				         1 } }.
		         {
			         '(?i)(hello)'.
			         'say HeLLo'.
			         #( 4 9 4 9 ) }.
		         {
			         '\d{2,4}-(\d\d)'.
			         'ab 1234-56'.
			         #( 3 10 8 10 ) }.
		         {
			         '(a*)(b*)c'.
			         'aabbc'.
			         #( 0 5 0 2 2 4 ) }.
		         {
			         '^\s*(\S+)\s*$'.
			         '   word   '.
			         #( 0 10 3 7 ) }.
		         {
			         '(?:(a)|b)+c'.
			         'abc'.
			         #( 0 3 0 1 ) }.
		         {
			         '\Aabc\z'.
			         'abc'.
			         #( 0 3 ) }.
		         {
			         '(\w+)\Z'.
			         trailing.
			         #( 4 7 4 7 ) }.
		         {
			         '[-+]?(\d+)(?:\.(\d+))?'.
			         'v -12.75 end'.
			         #( 2 8 3 5 6 8 ) }.
		         {
			         '(ab|cd)+x'.
			         'yabcdabx'.
			         #( 1 8 5 7 ) }.
		         {
			         '(\w+) \1'.
			         'say the the end'.
			         #( 4 11 4 7 ) }.
		         {
			         '(?<=\$)\d+'.
			         'cost $42 now'.
			         #( 6 8 ) }.
		         {
			         '(?<!\d)\d\d\d(?!\d)'.
			         'a1234 b567 c'.
			         #( 7 10 ) }.
		         {
			         '(a)?(?(1)b|c)'.
			         'xxc'.
			         #( 2 3 ) }.
		         {
			         '(\()?[^()]+(?(1)\))'.
			         'a(bc)d'.
			         #( 0 1 ) } }.
	self
		assert: (cases collect: [ :case | self offsetsOf: case first in: case second ])
		equals: (cases collect: [ :case | case third asArray ])
]
