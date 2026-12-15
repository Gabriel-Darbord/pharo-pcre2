"
What PCRE2 compiles an item matching one character to. Two kinds decide whether a repetition of the first can be made possessive before the second, which PCRE2 does when no character matches both.

PCRE2 compares kinds by form rather than by contents, so some kinds without a common character still count as overlapping here. The reverse is never followed: PCRE2 has a few pairs, such as \w before a combining mark, that do share characters and lose matches for it.

The type names the item; codes holds the characters of a literal, wide says whether a class takes none, some or all of the characters above 255, and family, value and negated describe a Unicode property.
"
Class {
	#name : 'PCRE2CharacterKind',
	#superclass : 'Object',
	#instVars : [
		'type',
		'predicate',
		'codes',
		'wide',
		'usesProperties',
		'family',
		'value',
		'negated',
		'acceptedBytes'
	],
	#classVars : [
		'Successors'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'private' }
PCRE2CharacterKind class >> acceptsEveryByte: aPredicate [

	^ (0 to: 255) allSatisfy: [ :code | aPredicate value: (PCRE2CodeUnit fromInteger: code) ]
]

{ #category : 'private' }
PCRE2CharacterKind class >> areCasePartners: kinds [
	"Whether these are one letter in its only two cases, which PCRE2 compiles as that letter without case."

	| codes |
	(kinds size = 2 and: [ kinds allSatisfy: [ :each | each isLiteral ] ]) ifFalse: [ ^ false ].
	codes := (kinds flatCollect: [ :each | each codes ]) asSet.
	^ codes size = 2 and: [ (PCRE2UnicodeData equivalents: codes anyOne) asSet = codes ]
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> classOf: kinds negated: negated predicate: aPredicate narrow: narrow [
	"What a class holding these kinds compiles to. In narrow mode no character is above 255."

	| wide properties |
	kinds size = 1 ifTrue: [
			| only |
			only := kinds first.
			only isLiteral ifTrue: [ ^ negated ifTrue: [ self type: #not predicate: aPredicate ] ifFalse: [ only ] ] ].
	(negated not and: [ self areCasePartners: kinds ]) ifTrue: [ ^ self codes: (kinds flatCollect: [ :each | each codes ]) asSet asArray ].
	wide := (kinds anySatisfy: [ :each | each wide == #all ])
		        ifTrue: [ #all ]
		        ifFalse: [
				        (kinds anySatisfy: [ :each | each wide == #some ])
					        ifTrue: [ #some ]
					        ifFalse: [ #none ] ].
	negated ifTrue: [
			wide := wide == #all
				        ifTrue: [ #none ]
				        ifFalse: [
						        wide == #none
							        ifTrue: [ #all ]
							        ifFalse: [ #some ] ] ].
	narrow ifTrue: [ wide := #none ].
	properties := kinds anySatisfy: [ :each | each usesProperties ].
	(properties not and: [ (narrow or: [ wide == #all ]) and: [ self acceptsEveryByte: aPredicate ] ]) ifTrue: [ ^ self type: #allAny predicate: nil ].
	^ self new
		  type: #class predicate: aPredicate;
		  wide: wide;
		  usesProperties: properties
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> codes: anArray [
	"A literal, with every case it matches."

	^ self new codes: anArray
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> codesOf: aCharacter acceptedBy: aPredicate [
	"The literal, and among the characters that can share a letter with it, those it matches in its case options."

	| code candidates |
	code := aCharacter asInteger.
	candidates := (PCRE2UnicodeData equivalents: code) asSet.
	candidates add: code.
	(#( 73 105 304 305 ) includes: code) ifTrue: [ candidates addAll: #( 73 105 304 305 ) ].
	^ self codes: (candidates select: [ :each | each = code or: [ aPredicate value: (PCRE2CodeUnit fromInteger: each) ] ]) asArray
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> escape: aCharacter unicode: unicode predicate: aPredicate [
	"The kind of \d, \w, \s, \h, \v and their negations."

	| types |
	(unicode and: [ 'dswDSW' includes: aCharacter ]) ifTrue: [
			^ self new
				  type: #property predicate: aPredicate;
				  family: (aCharacter asLowercase = $d
						   ifTrue: [ #category ]
						   ifFalse: [
								   aCharacter asLowercase = $s
									   ifTrue: [ #space ]
									   ifFalse: [ #word ] ])
				  value: (aCharacter asLowercase = $d ifTrue: [ #nd ])
				  negated: aCharacter isUppercase ].
	types := {
		         ($d -> #digit).
		         ($D -> #notDigit).
		         ($s -> #space).
		         ($S -> #notSpace).
		         ($w -> #word).
		         ($W -> #notWord).
		         ($h -> #horizontal).
		         ($H -> #notHorizontal).
		         ($v -> #vertical).
		         ($V -> #notVertical) } asDictionary.
	^ self type: (types at: aCharacter) predicate: aPredicate
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> extendedClass: aPredicate [
	"A class with set operations, which PCRE2 compares only with a literal."

	^ self type: #extended predicate: aPredicate
]

{ #category : 'initialization' }
PCRE2CharacterKind class >> initialize [
	"Which types can follow which without a character matching both, as PCRE2 tabulates it. Left out are the pairs of its table that do share characters, such as \S and \h with a no-break space."

	| afterWord |
	afterWord := #( space notWord newline horizontal vertical endBeforeFinalNewline endSubject endLine endLineMultiline ).
	Successors := IdentityDictionary new.
	Successors
		at: #digit put: #( notDigit ) , afterWord;
		at: #word put: afterWord;
		at: #notDigit put: #( digit endSubject );
		at: #notSpace put: #( space endSubject );
		at: #space put: #( digit notSpace word endSubject );
		at: #notWord put: #( digit word endSubject );
		at: #newline put: #( digit word horizontal endSubject );
		at: #notHorizontal put: #( horizontal endSubject );
		at: #horizontal put: #( digit word newline notHorizontal vertical endSubject );
		at: #notVertical put: #( newline vertical endSubject );
		at: #vertical put: #( digit word horizontal notVertical endSubject );
		at: #any put: #( endSubject );
		at: #anyButLineEnds put: #( newline endSubject );
		at: #allAny put: #( endSubject );
		at: #codeUnit put: #( endSubject );
		at: #grapheme put: #( endSubject )
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> posixClass: aPredicate negated: negated usesProperties: aBoolean [
	"A POSIX class, which is only ever part of a class."

	^ self new
		  type: #class predicate: aPredicate;
		  wide: (negated
				   ifTrue: [ #all ]
				   ifFalse: [ #none ]);
		  usesProperties: aBoolean
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> property: aString caseless: caseless negated: aBoolean predicate: aPredicate [
	"The kind of \p{...}, or of \P{...} when negated."

	| name negated family value key |
	name := PCRE2UnicodeData normalize: aString.
	negated := aBoolean.
	[ name beginsWith: '^' ] whileTrue: [
			name := name allButFirst.
			negated := negated not ].
	name = 'any' ifTrue: [
			^ negated
				  ifTrue: [ self posixClass: aPredicate negated: false usesProperties: false ]
				  ifFalse: [ self type: #allAny predicate: nil ] ].
	family := {
		          ('xan' -> #alphanumeric).
		          ('xwd' -> #word).
		          ('xps' -> #space).
		          ('xsp' -> #space).
		          ('xuc' -> #universalName).
		          ('ascii' -> #bool).
		          ('l&' -> #cased).
		          ('lc' -> #cased) } asDictionary at: name ifAbsent: [ nil ].
	family ifNil: [
			(PCRE2UnicodeData categoryNames includes: name asSymbol)
				ifTrue: [
						family := (caseless and: [ #( 'lu' 'll' 'lt' ) includes: name ])
							          ifTrue: [ #cased ]
							          ifFalse: [ #category ].
						value := name asSymbol ]
				ifFalse: [
						key := PCRE2UnicodeData unicodeProperties keyFor: aString.
						family := (key copyUpTo: $:) asSymbol.
						value := (key copyAfter: $:) asSymbol ] ].
	^ self new
		  type: #property predicate: aPredicate;
		  family: family value: value negated: negated
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> rangeWide: aSymbol [
	"A range inside a class, which holds all, some or none of the characters above 255."

	^ self new
		  type: #class predicate: nil;
		  wide: aSymbol
]

{ #category : 'instance creation' }
PCRE2CharacterKind class >> type: aSymbol predicate: aPredicate [

	^ self new type: aSymbol predicate: aPredicate
]

{ #category : 'private' }
PCRE2CharacterKind >> acceptedBytes [
	"The characters under 256 this item can match, one bit each. It is worked out once, since the same items are compared all through a match."

	^ acceptedBytes ifNil: [
			  acceptedBytes := (0 to: 255) inject: 0 into: [ :bits :code |
					                   (self refuses: code)
						                   ifTrue: [ bits ]
						                   ifFalse: [ bits + (1 bitShift: code) ] ] ]
]

{ #category : 'private' }
PCRE2CharacterKind >> categories [
	"The general categories holding a character this property takes."

	family == #space ifTrue: [ ^ self wholeCategories copyWith: #cc ].
	^ self wholeCategories
]

{ #category : 'accessing' }
PCRE2CharacterKind >> codes [

	^ codes
]

{ #category : 'initialization' }
PCRE2CharacterKind >> codes: anArray [

	codes := anArray.
	type := #literal.
	usesProperties := false
]

{ #category : 'accessing' }
PCRE2CharacterKind >> family [

	^ family
]

{ #category : 'initialization' }
PCRE2CharacterKind >> family: aSymbol value: valueSymbol negated: aBoolean [

	family := aSymbol.
	value := valueSymbol.
	negated := aBoolean.
	usesProperties := true
]

{ #category : 'private' }
PCRE2CharacterKind >> hasBytesDisjointFrom: follower [

	({
		 self.
		 follower } allSatisfy: [ :each |
			 each usesProperties not and: [ #( class digit notDigit space notSpace word notWord ) includes: each type ] ]) ifFalse: [ ^ false ].
	^ (self acceptedBytes bitAnd: follower acceptedBytes) = 0
]

{ #category : 'testing' }
PCRE2CharacterKind >> isBitmap [
	"Whether this is a class taking no character above 255 and no Unicode property, the only one PCRE2 compares with another class."

	^ type == #class and: [ wide == #none and: [ usesProperties not ] ]
]

{ #category : 'testing' }
PCRE2CharacterKind >> isCharacterType [
	"Whether this is an item such as . or \w, rather than a literal or a class."

	^ (#( literal not class ) includes: type) not
]

{ #category : 'testing' }
PCRE2CharacterKind >> isDisjointFrom: follower [
	"Whether PCRE2 finds that no character matches both this item and the one that follows it."

	codes ifNotNil: [ ^ codes allSatisfy: [ :code | follower refuses: code ] ].
	follower codes ifNotNil: [ :others | ^ others allSatisfy: [ :code | self refuses: code ] ].
	(self isBitmap or: [ follower isBitmap ]) ifTrue: [ ^ self hasBytesDisjointFrom: follower ].
	type == #property ifTrue: [ ^ self isPropertyDisjointFrom: follower ].
	^ (Successors at: type ifAbsent: [ #(  ) ]) includes: follower type
]

{ #category : 'testing' }
PCRE2CharacterKind >> isLiteral [

	^ codes isNotNil
]

{ #category : 'private' }
PCRE2CharacterKind >> isPropertyDisjointFrom: follower [
	"PCRE2 compares properties by the general categories they stand for, and gives up on the pairs it has no rule for."

	| families |
	follower type == #endSubject ifTrue: [ ^ true ].
	follower type == #property ifFalse: [ ^ false ].
	families := {
		            family.
		            follower family }.
	(family == follower family and: [ value == follower value ]) ifTrue: [ ^ negated ~= follower negated and: [ (#( bc bool scx ) includes: family) not ] ].
	families = #( sc sc ) ifTrue: [ ^ (negated or: [ follower negated ]) not ].
	(families allSatisfy: [ :each | #( category cased alphanumeric space word ) includes: each ]) ifFalse: [ ^ false ].
	((families includes: #cased) and: [ families includesAny: #( category word ) ]) ifTrue: [ ^ false ].
	((families includes: #word) and: [ (families includes: #alphanumeric) or: [ value == #po or: [ follower value == #po ] ] ]) ifTrue: [ ^ false ].
	(negated and: [ follower negated ]) ifTrue: [ ^ false ].
	negated ifTrue: [ ^ self wholeCategories includesAll: follower categories ].
	follower negated ifTrue: [ ^ follower wholeCategories includesAll: self categories ].
	^ (self categories includesAny: follower categories) not
]

{ #category : 'accessing' }
PCRE2CharacterKind >> negated [

	^ negated
]

{ #category : 'testing' }
PCRE2CharacterKind >> refuses: code [
	"Whether PCRE2 finds that this item cannot match the character with this code."

	codes ifNotNil: [ ^ (codes includes: code) not ].
	(#( newline endLine endBeforeFinalNewline ) includes: type) ifTrue: [ ^ (#( 10 11 12 13 133 8232 8233 ) includes: code) not ].
	type == #endSubject ifTrue: [ ^ true ].
	(predicate isNil or: [ #( bc bool ) includes: family ]) ifTrue: [ ^ false ].
	^ (predicate value: (PCRE2CodeUnit fromInteger: code)) not
]

{ #category : 'accessing' }
PCRE2CharacterKind >> type [

	^ type
]

{ #category : 'initialization' }
PCRE2CharacterKind >> type: aSymbol predicate: aPredicate [

	type := aSymbol.
	predicate := aPredicate.
	usesProperties := false
]

{ #category : 'accessing' }
PCRE2CharacterKind >> usesProperties [

	^ usesProperties
]

{ #category : 'accessing' }
PCRE2CharacterKind >> usesProperties: aBoolean [

	usesProperties := aBoolean
]

{ #category : 'accessing' }
PCRE2CharacterKind >> value [

	^ value
]

{ #category : 'private' }
PCRE2CharacterKind >> wholeCategories [
	"The general categories this property takes every character of."

	| prefixes |
	family == #cased ifTrue: [ ^ #( #lu #ll #lt ) ].
	(family == #category and: [ value size = 2 ]) ifTrue: [ ^ { value } ].
	prefixes := family == #category
		            ifTrue: [ value ]
		            ifFalse: [
				            family == #space
					            ifTrue: [ 'z' ]
					            ifFalse: [ 'ln' ] ].
	^ PCRE2UnicodeData categoryNames select: [ :each |
		  (each size = 2 and: [ each ~~ #lc and: [ prefixes includes: each first ] ]) or: [ family == #word and: [ #( #mn #pc ) includes: each ] ] ]
]

{ #category : 'accessing' }
PCRE2CharacterKind >> wide [
	"Whether this takes none, some or all of the characters above 255."

	wide ifNotNil: [ ^ wide ].
	codes ifNotNil: [
			^ (codes anySatisfy: [ :code | code > 255 ])
				  ifTrue: [ #some ]
				  ifFalse: [ #none ] ].
	(#( digit word space ) includes: type) ifTrue: [ ^ #none ].
	^ (#( horizontal vertical ) includes: type)
		  ifTrue: [ #some ]
		  ifFalse: [ #all ]
]

{ #category : 'accessing' }
PCRE2CharacterKind >> wide: aSymbol [

	wide := aSymbol
]
