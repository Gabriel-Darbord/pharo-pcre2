Extension { #name : 'PCRE2AssertionNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2AssertionNode >> dfaError [
	"DFA matching has no single way of matching whose start \K could move."

	^ kind == #resetStart
		  ifTrue: [ -42 ]
		  ifFalse: [ 0 ]
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2AssertionNode >> dfaExecuteIn: engine state: state [
	"An end of the subject that more text could move ends a hard partial match at once for \Z and \z, and only stops this state for $."

	(#( endSubject endBeforeFinalNewline endLine ) includes: kind) ifFalse: [ ^ self executeIn: engine state: state ].
	^ engine atEnd: kind state: state if: [ (self executeIn: engine state: state) isNotNil ]
]
