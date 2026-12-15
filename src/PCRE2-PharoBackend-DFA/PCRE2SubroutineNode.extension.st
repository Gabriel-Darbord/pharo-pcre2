Extension { #name : 'PCRE2SubroutineNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2SubroutineNode >> dfaExecuteIn: engine state: state [
	"A called group is matched on its own, and the match goes on after each of the lengths it can take."

	| nested |
	nested := state copy
		          tasks: nil;
		          alternations: nil;
		          yourself.
	^ engine matchCall: (self executeIn: engine state: nested) state: state
]
