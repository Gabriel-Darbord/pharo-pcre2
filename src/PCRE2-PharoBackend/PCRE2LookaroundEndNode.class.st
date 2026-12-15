"
Runtime continuation pushed behind a lookaround body to restore the position and the assertion and alternation scopes the assertion was entered with.
"
Class {
	#name : 'PCRE2LookaroundEndNode',
	#superclass : 'PCRE2PatternNode',
	#instVars : [
		'position',
		'previousAssertions',
		'previousAlternations'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'matching' }
PCRE2LookaroundEndNode >> acceptIn: engine state: state [

	state assertions ifNotNil: [ :frame | engine trimChoicesTo: frame first ].
	engine noteBacktrack.
	self executeIn: engine state: state.
	^ true
]

{ #category : 'matching' }
PCRE2LookaroundEndNode >> executeIn: engine state: state [

	state
		position: position;
		assertions: previousAssertions;
		alternations: previousAlternations.
	^ state
]

{ #category : 'accessing' }
PCRE2LookaroundEndNode >> position: offset [

	position := offset
]

{ #category : 'matching' }
PCRE2LookaroundEndNode >> position: offset assertions: assertions alternations: alternatives [

	position := offset.
	previousAssertions := assertions.
	previousAlternations := alternatives
]

{ #category : 'optimization' }
PCRE2LookaroundEndNode >> possessionKey [

	^ self class
]

{ #category : 'diagnostics' }
PCRE2LookaroundEndNode >> runtimeStorageSize [

	^ self sizeInMemory
]
