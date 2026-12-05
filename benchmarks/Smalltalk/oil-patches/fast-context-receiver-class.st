!Context methodsFor: 'accessing' stamp: 'cb 11/27/2026 10:00'!
receiverClass
	"Answer the class of the receiver, as objectClass: does.  The VM may answer it without materializing the receiver,
	 e.g. a closure an optimizing JIT dissolved, which reading it would materialize.  Otherwise read the receiver."
	<primitive: 217>
	^self objectClass: receiver! !

!Context methodsFor: 'printing' stamp: 'cb 12/4/2026 14:30'!
printOn: aStream
	"Take a CompiledBlock activation's nesting and home method from its outerCode chain, not from closureOrNil,
	 which may have no outerContext.  doesNotUnderstand:'s Message is in the nearest of 16 senders running the home method."
	| class homeMethod homeContext depth message mclass selector |
	method ifNil:
		[^super printOn: aStream].

	homeMethod := method.
	(method isCompiledCode and: [method isCompiledBlock])
		ifTrue:
			[[aStream nextPutAll: '[] in '.
			  (homeMethod := homeMethod outerCode) isCompiledCode
			  and: [homeMethod isCompiledBlock]] whileTrue.
			 homeMethod isCompiledCode ifFalse:
				[aStream nextPutAll: '(as yet unbound)'.
				 ^self]]
		ifFalse:
			[closureOrNil ifNotNil:
				[aStream nextPutAll: '[] in '.
				 closureOrNil outerContext ifNotNil:
					[:outer|
					 outer printOn: aStream.
					 ^self]]].

	class := self receiverClass.
	mclass := homeMethod methodClass.
	selector := homeMethod selector ifNil: [homeMethod defaultSelector].

	aStream nextPutAll: class name.
	mclass ~~ class ifTrue:
		[aStream nextPut: $(; nextPutAll: mclass name; nextPut: $)].
	aStream nextPutAll: '>>'; nextPutAll: selector.

	selector == #doesNotUnderstand: ifTrue:
		[homeContext := self.
		 depth := 0.
		 [(self objectClass: homeContext) == Context] whileTrue:
			[homeContext method == homeMethod ifTrue:
				[(homeContext stackPtr ifNil: [0]) > 0 ifTrue:
					[(self objectClass: (message := homeContext tempAt: 1)) == Message ifTrue:
						[aStream space.
						 message selector printOn: aStream]].
				 ^self].
			 (depth := depth + 1) > 16 ifTrue: [^self].
			 homeContext := homeContext sender]]! !

!MessageTally methodsFor: 'tallying' stamp: 'cb 11/27/2026 10:00'!
blockNestingCountOf: context
	"Follow closure outerContext until a CompiledBlock activation, then count its static outerCode
	 chain, which does not read closureOrNil."
	| count nest code closure |
	count := 0.
	nest := context.
	[nest ~~ nil] whileTrue:
		[((code := nest method) isCompiledCode and: [code isCompiledBlock]) ifTrue:
			[[count := count + 1.
			  (code := code outerCode) isCompiledCode
			  and: [code isCompiledBlock]] whileTrue.
			 ^count].
		 (closure := nest closure) ifNil: [^count].
		 count := count + 1.
		 nest := closure outerContext].
	^count! !

!ASPTally methodsFor: 'tallying' stamp: 'cb 11/27/2026 10:00'!
blockNestingCountOf: context
	"Follow closure outerContext until a CompiledBlock activation, then count its static outerCode
	 chain, which does not read closureOrNil."
	| count nest code closure |
	count := 0.
	nest := context.
	[nest ~~ nil] whileTrue:
		[((code := nest method) isCompiledCode and: [code isCompiledBlock]) ifTrue:
			[[count := count + 1.
			  (code := code outerCode) isCompiledCode
			  and: [code isCompiledBlock]] whileTrue.
			 ^count].
		 (closure := nest closure) ifNil: [^count].
		 count := count + 1.
		 nest := closure outerContext].
	^count! !
