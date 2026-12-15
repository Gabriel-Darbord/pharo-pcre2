"
Continuation of a possessive repetition of one character in the DFA matcher. As in PCRE2, each turn takes one character and leaves no state behind, so the match goes on after the repetition only where it can take no more.
"
Class {
	#name : 'PCRE2PossessiveRepeatFrame',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'repeat',
		'count'
	],
	#category : 'PCRE2-PharoBackend-DFA',
	#package : 'PCRE2-PharoBackend-DFA'
}

{ #category : 'matching' }
PCRE2PossessiveRepeatFrame >> dfaKey [

	^ {
		  self class.
		  repeat.
		  (repeat maximum ifNil: [ count min: repeat minimum ] ifNotNil: [ count ]) }
]

{ #category : 'matching' }
PCRE2PossessiveRepeatFrame >> executeIn: engine state: state [

	| next |
	count = repeat maximum ifTrue: [ ^ state ].
	next := repeat child executeIn: engine state: state copy.
	next ifNil: [ ^ count >= repeat minimum ifTrue: [ state ] ].
	next push: (self class new repeat: repeat count: count + 1).
	^ next
]

{ #category : 'accessing' }
PCRE2PossessiveRepeatFrame >> repeat: aRepeatNode count: anInteger [

	repeat := aRepeatNode.
	count := anInteger
]
