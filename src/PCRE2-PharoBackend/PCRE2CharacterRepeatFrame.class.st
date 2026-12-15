"
Runtime continuation for a repetition of single characters the engine counted off in one step. It holds where the shortest run it may be cut back to ends, and running it gives one character back. Built while matching, never by the parser.
"
Class {
	#name : 'PCRE2CharacterRepeatFrame',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'shortest'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'matching' }
PCRE2CharacterRepeatFrame >> executeIn: anEngine state: aState [
	"Give one character back and let the rest of the pattern run from there, keeping the shorter runs for later. The run may have begun inside a character, after \C, so going back by a character stops where the shortest run ends."

	aState position: ((anEngine subject previousOffsetFrom: aState position) max: shortest).
	aState position > shortest ifTrue: [ anEngine enqueue: (aState copy push: self) ].
	^ aState
]

{ #category : 'diagnostics' }
PCRE2CharacterRepeatFrame >> runtimeStorageSize [

	^ self sizeInMemory
]

{ #category : 'accessing' }
PCRE2CharacterRepeatFrame >> shortest: anInteger [

	shortest := anInteger
]
