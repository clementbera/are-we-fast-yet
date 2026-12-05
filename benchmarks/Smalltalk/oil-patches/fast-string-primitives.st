!ByteArray class methodsFor: 'byte based hash' stamp: 'cb 11/27/2026 10:00'!
hashBytes: aByteArray startingWith: speciesHash
	"Answer the hash of a byte-indexed collection, using speciesHash as the initial value.
	 See SmallInteger>>hashMultiply."
	<primitive: 152>
	
	^String stringHash: aByteArray initialHash: speciesHash! !

!ByteString methodsFor: 'private' stamp: 'cb 11/27/2026 10:00'!
hashWithInitialHash: speciesHash
	"Answer the hash of a byte-indexed string, using speciesHash as the initial value.
	 See SmallInteger>>hashMultiply."
	<primitive: 152>

	^super hashWithInitialHash: speciesHash! !

!ByteString class methodsFor: 'primitives' stamp: 'cb 11/27/2026 10:00'!
stringHash: aString initialHash: speciesHash
	"Answer the hash of a byte-indexed string, using speciesHash as the initial value.
	 See SmallInteger>>hashMultiply."
	<primitive: 152>
	
	^super stringHash: aString initialHash: speciesHash! !

!ByteString class methodsFor: 'primitives' stamp: 'cb 11/27/2026 10:00'!
indexOfAscii: anInteger inString: aString startingAt: start
	"Primitive.  Optional.  Fails unless anInteger and start are SmallIntegers, start is at least 1, and aString is a byte object."
	<primitive: 153>

	^super indexOfAscii: anInteger inString: aString startingAt: start! !

!ByteString class methodsFor: 'primitives' stamp: 'cb 11/27/2026 10:00'!
findFirstInString: aString inSet: inclusionMap startingAt: start
	"Primitive.  Optional.  Fails unless aString and inclusionMap are byte objects and start is a SmallInteger of at least 1."
	<primitive: 155>

	^super findFirstInString: aString inSet: inclusionMap startingAt: start! !

!ByteString methodsFor: 'comparing' stamp: 'cb 11/27/2026 10:00'!
findSubstring: key in: body startingAt: start matchTable: matchTable
	"Answer the index in the string body at which the substring key first occurs, at or beyond start.  The match is determined using matchTable, which can be used to effect, eg, case-insensitive matches.  If no match is found, zero will be returned.
	 Primitive.  Optional.  Fails unless key and body are byte objects but not CompiledMethods, start is a SmallInteger,
	 and matchTable is a byte object of at least 256 bytes."
	<primitive: 154>

	key size = 0 ifTrue: [^0].
	^super findSubstring: key in: body startingAt: (start max: 1) matchTable: matchTable
"
' ' findSubstring: 'abc' in: 'abcdefabcd' startingAt: 1 matchTable: CaseSensitiveOrder 1
' ' findSubstring: 'abc' in: 'abcdefabcd' startingAt: 2 matchTable: CaseSensitiveOrder 7
' ' findSubstring: 'abc' in: 'abcdefabcd' startingAt: 8 matchTable: CaseSensitiveOrder 0
' ' findSubstring: 'abc' in: 'abcdefABcd' startingAt: 2 matchTable: CaseSensitiveOrder 0
' ' findSubstring: 'abc' in: 'abcdefABcd' startingAt: 2 matchTable: CaseInsensitiveOrder 7
"! !

!ByteString methodsFor: 'comparing' stamp: 'cb 11/27/2026 10:00'!
findSubstring: key in: body startingAt: start
	"Answer the index in the string body at which the substring key first occurs, at or beyond start, else zero.
	 Primitive.  Optional.  Fails unless key and body are byte objects but not CompiledMethods, and start is a SmallInteger."
	<primitive: 154>

	key size = 0 ifTrue: [^0].
	^super findSubstring: key in: body startingAt: (start max: 1) matchTable: nil! !

!String methodsFor: 'accessing' stamp: 'cb 11/27/2026 10:00'!
findSubstring: key in: body startingAt: start
	"Answer the index in the string body at which the substring key first occurs, at or beyond start, else zero."

	key size = 0 ifTrue: [^0].
	^self findSubstring: key in: body startingAt: (start max: 1) matchTable: nil! !

!String methodsFor: 'comparing' stamp: 'cb 11/27/2026 10:00'!
compareWith: aString
	"Answer a negative integer, zero or a positive integer if the receiver sorts before, the same as or after aString
	 in ascii order; for byte strings the difference of their first differing bytes, else of their sizes, otherwise
	 -1, 0 or 1; not 1, 2 or 3 as compare:with:collated:.
	 Primitive.  Optional.  Uses primitive 156, which is identical to primitive 158 on current VMs and fails safely
	 to the fallback code below on older Cog JITs where primitive 158 was implemented wrongly."
	<primitive: 156>
	^self compareWith: aString collated: AsciiOrder! !
