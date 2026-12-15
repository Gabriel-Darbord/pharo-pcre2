Extension { #name : 'PCRE2LookbehindNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2LookbehindNode >> dfaError [
	"DFA matching has no lookbehind that can be left for another choice or that has a branch of several lengths."

	^ (atomic = false or: [ branches anySatisfy: [ :branch | (self minimumLengthFor: branch) ~= (self maximumLengthFor: branch) ] ])
		  ifTrue: [ -42 ]
		  ifFalse: [ 0 ]
]
