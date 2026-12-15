"
\X. Matches one extended grapheme cluster, using the pinned Unicode grapheme-break data.
"
Class {
	#name : 'PCRE2GraphemeNode',
	#superclass : 'PCRE2PatternNode',
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'optimization' }
PCRE2GraphemeNode >> characterKind [

	^ PCRE2CharacterKind type: #grapheme predicate: nil
]

{ #category : 'matching' }
PCRE2GraphemeNode >> executeIn: engine state: state [

	state position >= engine subject size ifTrue: [
			engine notePartial: state.
			^ nil ].
	state position: (PCRE2UnicodeData graphemeEndIn: engine subject from: state position).
	state position = engine subject size ifTrue: [ engine noteUnfinished: state ].
	^ state
]

{ #category : 'testing' }
PCRE2GraphemeNode >> isGroup [

	^ false
]

{ #category : 'accessing' }
PCRE2GraphemeNode >> minimumLength [

	^ 1
]
