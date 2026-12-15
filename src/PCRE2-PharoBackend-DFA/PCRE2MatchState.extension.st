Extension { #name : 'PCRE2MatchState' }

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2MatchState >> dfaKey [

	| node keys |
	keys := OrderedCollection new.
	node := tasks.
	[ node isNotNil ] whileTrue: [
			keys add: node first dfaKey.
			node := node second ].
	^ {
		  position.
		  keys asArray }
]

{ #category : '*PCRE2-PharoBackend-DFA' }
PCRE2MatchState >> moveTo: newPosition [
	"Carry this state over to another subject, which goes on from where this one stopped."

	| nodes link distance |
	distance := position - newPosition.
	nodes := OrderedCollection new.
	link := tasks.
	[ link isNotNil ] whileTrue: [
			nodes add: (link first movedBack: distance).
			link := link second ].
	self tasks: nil.
	nodes reverseDo: [ :node | self push: node ].
	position := newPosition
]
