Extension { #name : 'PCRE2AtomicNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2AtomicNode >> dfaExecuteIn: engine state: state [
	"PCRE2 has possessive forms for a repeated character and for a group repeated without limit. It wraps the other repetitions in an atomic group."

	possessive = true ifFalse: [ ^ self executeIn: engine state: state ].
	^ child dfaExecutePossessiveIn: engine state: state within: self
]
