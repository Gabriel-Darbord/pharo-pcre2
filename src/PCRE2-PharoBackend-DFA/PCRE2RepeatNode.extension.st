Extension { #name : 'PCRE2RepeatNode' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2RepeatNode >> dfaExecutePossessiveIn: engine state: state within: anAtomicNode [

	| last |
	child characterKind ifNotNil: [ :kind |
			^ (minimum = 1 and: [ maximum isNotNil and: [ kind isCharacterType ] ])
				  ifTrue: [ anAtomicNode executeIn: engine state: state ]
				  ifFalse: [ engine possessRepeat: self state: state ] ].
	(maximum isNil and: [ child isGroup and: [ child isAtomicGroup not ] ]) ifFalse: [ ^ anAtomicNode executeIn: engine state: state ].
	minimum < 2 ifTrue: [ ^ engine possessGroup: child optional: minimum = 0 state: state ].
	last := self copy
		        minimum: 1;
		        yourself.
	^ PCRE2AtomicNode new
		  child: (PCRE2SequenceNode new children: {
						   (PCRE2RepeatNode new
							    child: child;
							    minimum: minimum - 1;
							    maximum: minimum - 1;
							    greedy: true;
							    yourself).
						   (PCRE2AtomicNode new
							    possessive: true;
							    child: last;
							    yourself) });
		  executeIn: engine state: state
]
