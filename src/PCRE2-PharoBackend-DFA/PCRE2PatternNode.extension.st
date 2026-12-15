Extension { #name : 'PCRE2PatternNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2PatternNode >> dfaError [

	^ 0
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2PatternNode >> dfaExecuteIn: engine state: state [
	"Run this item in the DFA matcher, which follows every alternative at once."

	^ self executeIn: engine state: state
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2PatternNode >> dfaExecutePossessiveIn: engine state: state within: anAtomicNode [
	"A possessive quantifier that asks for one item leaves a literal or a class as it is. PCRE2 puts anything else in an atomic group."

	^ (self characterKind isNil or: [ self characterKind isCharacterType ])
		  ifTrue: [ anAtomicNode executeIn: engine state: state ]
		  ifFalse: [ self executeIn: engine state: state ]
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2PatternNode >> dfaKey [

	^ self
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2PatternNode >> movedBack: distance [
	"This item in a state carried over to a subject that starts this many characters later."

	^ self
]
