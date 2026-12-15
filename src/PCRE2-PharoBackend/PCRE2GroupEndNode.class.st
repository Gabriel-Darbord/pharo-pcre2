"
The closing bracket of a group that needs nothing done there. It is in the task list only for PCRE2PossessionAnalysis, which has to know where a group ends.
"
Class {
	#name : 'PCRE2GroupEndNode',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'atomic'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'accessing' }
PCRE2GroupEndNode class >> atomic [
	"The end of an atomic group that PCRE2PossessionAnalysis read its way into."

	^ self new atomic: true
]

{ #category : 'accessing' }
PCRE2GroupEndNode >> atomic: aBoolean [

	atomic := aBoolean
]

{ #category : 'matching' }
PCRE2GroupEndNode >> executeIn: engine state: state [

	^ state
]

{ #category : 'accessing' }
PCRE2GroupEndNode >> maximumLength [

	^ 0
]

{ #category : 'optimization' }
PCRE2GroupEndNode >> possessionIn: analysis [

	^ atomic = true
		  ifTrue: [ analysis atAtomicEnd ]
		  ifFalse: [ analysis atGroupEnd ]
]

{ #category : 'optimization' }
PCRE2GroupEndNode >> possessionKey [

	^ {
		  self class.
		  atomic = true }
]
