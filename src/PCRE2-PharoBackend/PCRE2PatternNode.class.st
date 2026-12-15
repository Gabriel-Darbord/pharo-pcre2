"
Abstract executable node of a pattern compiled by the Pharo backend. executeIn:state: pushes what still has to run onto the task list of the state and answers the state to continue with, or nil when the node fails, so matching is a loop over tasks rather than recursion. Nodes also answer the static facts the backend needs: lookbehind length bounds, start optimizations, DFA support and runtime storage.
"
Class {
	#name : 'PCRE2PatternNode',
	#superclass : 'Object',
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'testing' }
PCRE2PatternNode class >> isAbstract [

	^ self == PCRE2PatternNode
]

{ #category : 'matching' }
PCRE2PatternNode >> acceptIn: engine state: state [

	^ false
]

{ #category : 'optimization' }
PCRE2PatternNode >> acceptsEveryCharacter [
	"Whether nothing in the subject refuses this item, as for the dot of a pattern compiled with dotall, or [\s\S]."

	^ self characterKind ifNil: [ false ] ifNotNil: [ :kind | kind type == #allAny ]
]

{ #category : 'optimization' }
PCRE2PatternNode >> acceptsEveryCharacterButLineEnds [
	"Whether this is the dot of a pattern compiled without dotall, which only a line terminator refuses."

	^ false
]

{ #category : 'parsing' }
PCRE2PatternNode >> asRepeated [
	"This item as what a quantifier repeats."

	^ self
]

{ #category : 'generating' }
PCRE2PatternNode >> asciiTable [
	"The table a written matcher reads to decide whether this item accepts a byte, or nil when it is not one character or a table cannot describe it. Only entries under 128 are read."

	^ nil
]

{ #category : 'accessing' }
PCRE2PatternNode >> bracket [
	"Note that this is the whole body of a group. Only a plain sequence leaves no trace of that of its own."

	^ self
]

{ #category : 'accessing' }
PCRE2PatternNode >> branches [
	"The alternatives of a group whose body this is."

	^ { self }
]

{ #category : 'testing' }
PCRE2PatternNode >> canAccept [

	^ false
]

{ #category : 'testing' }
PCRE2PatternNode >> canBeRepeated [

	^ true
]

{ #category : 'optimization' }
PCRE2PatternNode >> characterKind [
	"What PCRE2 compiles this to when it matches one character, or nil."

	^ nil
]

{ #category : 'accessing' }
PCRE2PatternNode >> compiledCopies [
	"How many times PCRE2 writes what this holds into the compiled pattern."

	^ 1
]

{ #category : 'matching' }
PCRE2PatternNode >> conditionalIn: engine state: state [

	^ (self executeIn: engine state: state) isNotNil
]

{ #category : 'testing' }
PCRE2PatternNode >> endsPossessiveLoop [
	"Whether this is the end of a turn of a group repeated possessively and without limit."

	^ false
]

{ #category : 'matching' }
PCRE2PatternNode >> executeIn: engine state: state [

	self subclassResponsibility
]

{ #category : 'optimization' }
PCRE2PatternNode >> firstLiteral [

	^ nil
]

{ #category : 'optimization' }
PCRE2PatternNode >> firstLiteralPredicate [

	^ self firstLiteral ifNotNil: [ self startPredicate ]
]

{ #category : 'optimization' }
PCRE2PatternNode >> isAnchoredIn: analysis [
	"Whether a branch starting here can only match at one place, so that the engine never has to try again further along."

	^ false
]

{ #category : 'testing' }
PCRE2PatternNode >> isAtomicGroup [

	^ false
]

{ #category : 'testing' }
PCRE2PatternNode >> isGroup [
	"Whether PCRE2 compiles this as brackets, and so repeats it as a group rather than as a single item."

	^ true
]

{ #category : 'optimization' }
PCRE2PatternNode >> isSignificantForStart [
	"Whether the start optimizations have to look at this node, or can pass over it as PCRE2 does."

	^ true
]

{ #category : 'testing' }
PCRE2PatternNode >> isSingleCharacter [
	"Whether this node matches exactly one character and nothing else, which lets a repetition of it be counted off in one step."

	^ false
]

{ #category : 'testing' }
PCRE2PatternNode >> isSkippable [
	"Whether PCRE2 can look past this group when a repetition allows it to be left out."

	^ false
]

{ #category : 'optimization' }
PCRE2PatternNode >> isStartLineIn: analysis [
	"Whether a branch starting here can only match at the start of a line, so that the engine can jump from one line to the next."

	^ false
]

{ #category : 'accessing' }
PCRE2PatternNode >> lengthBoundsUsing: groups names: names visited: visited [

	^ {
		  self minimumLength.
		  self maximumLength }
]

{ #category : 'accessing' }
PCRE2PatternNode >> lookbehindBranches [

	^ { self }
]

{ #category : 'accessing' }
PCRE2PatternNode >> maximumLength [

	^ nil
]

{ #category : 'accessing' }
PCRE2PatternNode >> minimumLength [

	^ 0
]

{ #category : 'optimization' }
PCRE2PatternNode >> possessionIn: analysis [
	"Whether a repetition before this item can be made possessive, or nil to look at what comes after it. PCRE2 gives up on any item it has no rule for."

	^ self characterKind
		  ifNil: [ false ]
		  ifNotNil: [ :kind | analysis compareWith: kind optional: false ]
]

{ #category : 'optimization' }
PCRE2PatternNode >> possessionKey [
	"What PCRE2PossessionAnalysis tells this item apart by."

	^ self
]

{ #category : 'optimization' }
PCRE2PatternNode >> possessionOfPossessiveIn: analysis [

	^ self possessionIn: analysis
]

{ #category : 'parsing' }
PCRE2PatternNode >> repeatMinimum: minimum maximum: maximum greedy: greedy [

	^ PCRE2RepeatNode new
		  child: ((minimum = 1 and: [ maximum = 1 ])
				   ifTrue: [ self ]
				   ifFalse: [ self asRepeated ]);
		  minimum: minimum;
		  maximum: maximum;
		  greedy: greedy
]

{ #category : 'optimization' }
PCRE2PatternNode >> requiredNodeSuchThat: aBlock [
	"The last character every match has, among those the block accepts, or nil."

	^ nil
]

{ #category : 'diagnostics' }
PCRE2PatternNode >> runtimeStorageSize [

	^ 0
]

{ #category : 'optimization' }
PCRE2PatternNode >> startPredicate [

	^ nil
]

{ #category : 'optimization' }
PCRE2PatternNode >> startPredicateOf: predicates [
	"One predicate standing for a group of them. A single one answers for itself rather than through a collection walked once for every start position."

	| tests |
	predicates size = 1 ifTrue: [ ^ predicates anyOne ].
	tests := predicates asArray.
	^ [ :character | tests anySatisfy: [ :test | test value: character ] ]
]

{ #category : 'testing' }
PCRE2PatternNode >> terminatesWithAccept [

	^ false
]

{ #category : 'generating' }
PCRE2PatternNode >> writeInto: aGenerator at: position then: aBlock [
	"Write this item into a generated matcher, the block writing what follows it. A node with a table is one character; what no subclass answers for is left to the engine."

	^ self asciiTable ifNil: [ aGenerator refuse ] ifNotNil: [ :table | aGenerator writeSingle: table at: position then: aBlock ]
]

{ #category : 'generating' }
PCRE2PatternNode >> writePossessivelyInto: aGenerator at: position then: aBlock [
	"Only a repetition can be possessive."

	^ aGenerator refuse
]
