"
\R. Matches a line terminator under the convention the pattern or the compile context selected.
"
Class {
	#name : 'PCRE2NewlineNode',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'convention',
		'repeated'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'parsing' }
PCRE2NewlineNode >> asRepeated [
	"PCRE2 does not wait for the second half of a CRLF in a repeated \R."

	^ self copy beRepeated
]

{ #category : 'initialization' }
PCRE2NewlineNode >> beRepeated [

	repeated := true
]

{ #category : 'optimization' }
PCRE2NewlineNode >> characterKind [

	^ PCRE2CharacterKind type: #newline predicate: nil
]

{ #category : 'accessing' }
PCRE2NewlineNode >> convention: policy [

	convention := policy
]

{ #category : 'matching' }
PCRE2NewlineNode >> executeIn: engine state: state [

	| length start |
	start := state position.
	length := convention lengthAt: start + 1 in: engine subject.
	length = 0 ifTrue: [
			start = engine subject size ifTrue: [ engine notePartial: state ].
			^ nil ].
	state position: start + length.
	(repeated ~= true and: [ state position = engine subject size and: [ (engine subject codeUnitAtOffset: state position - 1) = 13 ] ])
		ifTrue: [ engine noteUnfinished: state ].
	^ state
]

{ #category : 'testing' }
PCRE2NewlineNode >> isGroup [

	^ false
]

{ #category : 'accessing' }
PCRE2NewlineNode >> maximumLength [

	^ 2
]

{ #category : 'accessing' }
PCRE2NewlineNode >> minimumLength [

	^ 1
]
