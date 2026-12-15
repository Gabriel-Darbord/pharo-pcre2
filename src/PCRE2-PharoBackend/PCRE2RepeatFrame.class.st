"
Runtime continuation for one turn of a repetition. It carries the turn count and the position and captures of the previous turn, which is how the engine stops a repetition whose body matches nothing. Built while matching, never by the parser.
"
Class {
	#name : 'PCRE2RepeatFrame',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'repeat',
		'count',
		'previousPosition',
		'previousCaptures'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'accessing' }
PCRE2RepeatFrame >> count [

	^ count
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> count: anInteger [

	count := anInteger
]

{ #category : 'testing' }
PCRE2RepeatFrame >> endsPossessiveLoop [

	^ repeat isPossessive and: [ repeat maximum isNil and: [ count >= repeat minimum ] ]
]

{ #category : 'matching' }
PCRE2RepeatFrame >> executeIn: anEngine state: aState [

	| canStop canRepeat next |
	canStop := count >= repeat minimum.
	(canStop and: [ count > 0 and: [ repeat returnsAfterEachTurn ] ]) ifTrue: [ anEngine noteBacktrack ].
	canRepeat := repeat maximum
		             ifNil: [ canStop not or: [ previousPosition ~= aState position ] ]
		             ifNotNil: [ :maximum |
				             count < maximum and: [
						             previousPosition ~= aState position or: [
								             (previousCaptures isNotNil and: [ previousCaptures ~= aState captures ]) or: [
									             canStop not or: [ anEngine hasCallouts ] ] ] ] ].
	canRepeat ifFalse: [ ^ canStop ifTrue: [ aState ] ].
	next := aState copy.
	next push: (self class new
			 repeat: repeat;
			 count: count + 1;
			 previousPosition: aState position;
			 previousCaptures: ((repeat maximum isNotNil and: [ repeat child maximumLength = 0 ]) ifTrue: [ aState captures copy ])).
	next push: repeat child.
	canStop ifFalse: [ ^ next ].
	repeat greedy
		ifTrue: [
				anEngine enqueue: aState.
				^ next ]
		ifFalse: [
				anEngine enqueue: next.
				^ aState ]
]

{ #category : 'optimization' }
PCRE2RepeatFrame >> possessionIn: analysis [

	analysis atGroupEnd ifNotNil: [ ^ false ].
	^ analysis readRepeat: repeat after: count
]

{ #category : 'optimization' }
PCRE2RepeatFrame >> possessionKey [
	"The turns of a group repeated without limit are all alike once it has run as often as it must."

	^ {
		  repeat.
		  (repeat maximum ifNil: [ count min: (repeat minimum max: 1) ] ifNotNil: [ count ]) }
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> previousCaptures: captures [

	previousCaptures := captures
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> previousPosition [

	^ previousPosition
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> previousPosition: anInteger [

	previousPosition := anInteger
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> repeat [

	^ repeat
]

{ #category : 'accessing' }
PCRE2RepeatFrame >> repeat: aRepeatNode [

	repeat := aRepeatNode
]

{ #category : 'diagnostics' }
PCRE2RepeatFrame >> runtimeStorageSize [

	^ self sizeInMemory
]
