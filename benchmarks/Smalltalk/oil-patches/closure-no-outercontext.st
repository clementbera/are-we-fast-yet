!InstructionClient methodsFor: 'instruction decoding' stamp: 'cb 11/27/2026 10:00'!
pushFullClosure: aCompiledBlock numCopied: numCopied receiverOnStack: receiverOnStack ignoreOuterContext: ignoreOuterContext
	"Push Full Closure bytecode with flags; by default decode it as the plain Push Full Closure bytecode."
	^self pushFullClosure: aCompiledBlock numCopied: numCopied! !

!Context methodsFor: 'instruction decoding' stamp: 'cb 11/27/2026 10:00'!
pushFullClosure: aCompiledBlock numCopied: numCopied receiverOnStack: receiverOnStack ignoreOuterContext: ignoreOuterContext
	"Simulate the action of a 'closure copy' bytecode whose result is the new FullBlockClosure
	 for the supplied compiled block.  If receiverOnStack the receiver was pushed before the
	 copied values; if ignoreOuterContext the closure has no outerContext."
	| copiedValues |
	numCopied > 0 ifTrue:
		[copiedValues := Array new: numCopied.
		 numCopied to: 1 by: -1 do:
			[:i|
			copiedValues at: i put: self pop]].
	self push: ((FullBlockClosure new: numCopied)
				receiver: (receiverOnStack ifTrue: [self pop] ifFalse: [receiver])
				outerContext: (ignoreOuterContext ifFalse: [self])
				method: aCompiledBlock
				copiedValues: copiedValues)! !

!Decompiler methodsFor: 'instruction decoding' stamp: 'cb 11/27/2026 10:00'!
pushFullClosure: aCompiledBlock numCopied: numCopied receiverOnStack: receiverOnStack ignoreOuterContext: ignoreOuterContext
	"Source cannot express an explicit closure receiver, so drop it from below the closure."
	| closure |
	self pushFullClosure: aCompiledBlock numCopied: numCopied.
	receiverOnStack ifTrue:
		[closure := stack removeLast.
		 stack removeLast.
		 stack addLast: closure]! !

!InstructionPrinter methodsFor: 'instruction decoding' stamp: 'cb 11/27/2026 10:00'!
pushFullClosure: aCompiledBlock numCopied: numCopied receiverOnStack: receiverOnStack ignoreOuterContext: ignoreOuterContext
	"Print the Push Full Closure bytecode, with those of its flags that are set."
	| literalIndex flags |
	flags := String new.
	receiverOnStack ifTrue: [flags := flags, ' receiverOnStack: true'].
	ignoreOuterContext ifTrue: [flags := flags, ' ignoreOuterContext: true'].
	literalIndex := method literals identityIndexOf: aCompiledBlock.
	literalIndex = 0
		ifTrue:
			[self
				print: 'closureNumCopied: {1} numArgs: {2}{3}'
				withArguments: {numCopied. aCompiledBlock numArgs. flags}]
		ifFalse:
			[self
				print: 'pushFullClosure: (self literalAt: {1}) numCopied: {2}{3}'
				withArguments: {literalIndex. numCopied. flags}
				comment: 'numArgs: ' , aCompiledBlock numArgs].
	
	fullBlockRecursionSelector ifNotNil:
		[(self class on: aCompiledBlock)
			indent: self indent + 1;
			perform: fullBlockRecursionSelector with: stream]! !

!InstructionPrinter methodsFor: 'instruction decoding' stamp: 'cb 11/27/2026 10:00'!
pushFullClosure: aCompiledBlock numCopied: numCopied
	self pushFullClosure: aCompiledBlock numCopied: numCopied receiverOnStack: false ignoreOuterContext: false! !

!FullBlockClosure methodsFor: 'comparing' stamp: 'cb 11/27/2026 10:00'!
= aClosure
	"Without outerContexts, closures of the same block are equal if they have the same receiver and identical copied
	 values; not merely equal ones, since a copied temp vector is state the closure shares with others."
	self == aClosure ifTrue: [^true].
	aClosure class == self class ifFalse: [^false].
	^startpcOrMethod = aClosure method
	 and: [self numCopiedValues = aClosure numCopiedValues
	 and: [(outerContext = aClosure outerContext
			and: [outerContext notNil
				or: [receiver == aClosure receiver
				and: [(1 to: self numCopiedValues) allSatisfy: [:i| (self copiedValueAt: i) == (aClosure copiedValueAt: i)]]]])
		or: [self isClean]]]! !

!BlockClosure methodsFor: 'debugger access' stamp: 'cb 11/27/2026 10:00'!
sender
	"Answer the context that sent the message that created the receiver, if it has an outerContext."

	^outerContext ifNotNil: [outerContext sender]! !

!BlockClosure methodsFor: 'printing' stamp: 'cb 11/27/2026 10:00'!
printOn: aStream
	| home |
	aStream nextPutAll: '[closure] in '.
	(outerContext isNil and: [self isFullBlock]) ifTrue:
		[home := startpcOrMethod.
		 [home isCompiledCode and: [home isCompiledBlock]] whileTrue:
			[home := home outerCode].
		 home isCompiledCode ifFalse:
			[^aStream nextPutAll: '(as yet unbound)'].
		 ^home printReferenceOn: aStream].
	outerContext printOn: aStream! !

!Context methodsFor: 'testing' stamp: 'cb 11/27/2026 10:00'!
hasHome: aContext

	self == aContext ifTrue: [^ true].
	closureOrNil ifNil: [^ false].
	^ closureOrNil outerContext ifNil: [false] ifNotNil: [:outer | outer hasHome: aContext]! !

!Context methodsFor: 'accessing' stamp: 'cb 11/27/2026 10:00'!
livingHome

	self isDead ifTrue: [^ nil].
	closureOrNil ifNil: [^ self].
	^ (closureOrNil outerContext ifNotNil: [:outer | outer livingHome]) ifNil: [self]! !

!Process methodsFor: 'changing suspended state' stamp: 'cb 11/27/2026 10:00'!
synchronousHomeOf: aContext
	"Answer the living home of aContext, assuming that a closure without an outerContext is evaluated
	 synchronously, by the nearest sender with the same home method.  The search only goes down the
	 sender chain, and gives up at a sender that is not a Context with a method, or at a cycle."
	| home homeMethod target ctxt slow steps |
	home := ctxt := slow := aContext livingHome.
	steps := 0.
	[home notNil and: [home isClosureContext and: [home outerContext isNil]]] whileTrue:
		[homeMethod := home homeMethod.
		 target := nil.
		 [ctxt := ctxt sender.
		  (steps := steps + 1) even ifTrue: [slow := slow sender].
		  ((home objectClass: ctxt) == Context and: [ctxt method isCompiledCode and: [ctxt ~~ slow]]) ifFalse:
			[^home].
		  (target isNil and: [ctxt homeMethod == homeMethod]) ifTrue:
			[target := ctxt livingHome ifNil: [^home]].
		  ctxt == target] whileFalse.
		 home := target].
	^home! !

!Process methodsFor: 'changing suspended state' stamp: 'cb 11/27/2026 10:00'!
stepToHome: aContext 
	"Resume self until the home of top context is aContext.  Top context may be a block context.
	 Catch any UnhandledErrors that are created while stepping, answering the relevant signalerContext
	 if so. Note that this will cause weird effects if using through to step through UnhandledError
	 code, but as the doctor ordered, don't do that; use over or into instead.
	 A closure without an outerContext is assumed to be evaluated synchronously (see synchronousHomeOf:)."
	
	^Processor activeProcess
		evaluate:
			[| home anError |
			home := self synchronousHomeOf: aContext. "aContext home may legitimally be dead, e.g. doing the following statements separately from a workspace:
				
				p := Process forContext: ([[] ensure: []] asContext) priority: 40.
				p debug. 'step through #ensure:'"
			[suspendedContext := suspendedContext step.
			 home isDead or: [suspendedContext isDead or: [(suspendedContext hasHome: home)
				or: [suspendedContext homeMethod == home homeMethod
					and: [(self synchronousHomeOf: suspendedContext) == home]]]]] whileFalse:
				[(suspendedContext selector == #signalForException:
				 and: [(suspendedContext receiver isBehavior and: [
						suspendedContext receiver includesBehavior: UnhandledError])
				 and: [anError := suspendedContext tempAt: 1.
					   ((suspendedContext objectClass: anError) includesBehavior: Exception)
				 and: [anError canSearchForSignalerContext]]]) ifTrue:
					[anError signalerContext ifNotNil:
						[:unhandledErrorSignalerContext|
						[unhandledErrorSignalerContext == suspendedContext] whileFalse:
							[self completeStep: suspendedContext].
						"Give a debugger a chance to update its title to reflect the new exception"
						 Notification new
							tag: {unhandledErrorSignalerContext. anError};
							signal.
						^unhandledErrorSignalerContext]]].
			suspendedContext]
		onBehalfOf: self! !

!InstructionStream methodsFor: 'scanning' stamp: 'cb 11/27/2026 10:00'!
scanForInstructionSequence: naryBlock
	"naryBlock is a block taking one or more arguments.
	 Evaluate it for each sequence of instructions of length
	 n in the receiver until naryBlock evaluates to true.
	 Answer if naryBlock evaluated to true."
	| instructions closureSelectors |
	closureSelectors := #(pushFullClosure:numCopied: pushFullClosure:numCopied:receiverOnStack:ignoreOuterContext:).
	instructions := OrderedCollection withAll: ((1 to: naryBlock numArgs) collect:
						[:ign|
						 self atEnd ifFalse:
							[self nextInstruction]]).
	instructions last ifNil: "not enough instructions, so no match in this method, but must check for blocks"
		[instructions do:
			[:instOrNil|
			  instOrNil ifNil: [^false].
			  ((closureSelectors includes: instOrNil selector)
			  and: [(self class on: instOrNil argument) scanForInstructionSequence: naryBlock]) ifTrue:
				[^true]]].
	[(naryBlock valueWithArguments: instructions asArray) ifTrue:
		[^true].
	 ((closureSelectors includes: instructions first selector)
	  and: [(self class on: instructions first argument) scanForInstructionSequence: naryBlock]) ifTrue:
		[^true].
	 self atEnd] whileFalse:
		[instructions removeFirst; addLast: self nextInstruction].
	^false! !

!EncoderForSistaV1 methodsFor: 'bytecode generation' stamp: 'cb 11/27/2026 10:00'!
genPushFullClosure: compiledBlockLiteralIndex numCopied: numCopied receiverOnStack: receiverOnStack ignoreOuterContext: ignoreOuterContext
	"*	249		11111001 	xxxxxxxx	siyyyyyy	push Closure Compiled block literal index xxxxxxxx (+ Extend A * 256) numCopied yyyyyy receiverOnStack: s = 1 ignoreOuterContext: i = 1"
	| extendedIndex |
	(numCopied < 0 or: [numCopied > 63]) ifTrue:
		[^self outOfRangeError: 'num copied' index: numCopied range: 0 to: 63].
	(compiledBlockLiteralIndex < 0 or: [compiledBlockLiteralIndex > 32767]) ifTrue:
		[^self outOfRangeError: 'index' index: compiledBlockLiteralIndex range: 0 to: 32767].
	(extendedIndex := compiledBlockLiteralIndex) > 255 ifTrue:
		[self genUnsignedSingleExtendA: extendedIndex // 256.
		 extendedIndex := extendedIndex \\ 256].
	stream
		nextPut: 249;
		nextPut: extendedIndex;
		nextPut: receiverOnStack asBit << 7 + (ignoreOuterContext asBit << 6) + numCopied! !

(BlockNode classPool includesKey: #EnforceFullBlockClosureOuterContext) ifFalse:
	[BlockNode addClassVarName: 'EnforceFullBlockClosureOuterContext']!

!BlockNode class methodsFor: 'preferences' stamp: 'cb 11/27/2026 10:00'!
enforceFullBlockClosureOuterContext
	<preference: 'Enforce FullBlockClosure outerContext'
		category: 'Compiler'
		description: 'If enabled, every FullBlockClosure is created with an outerContext.  If disabled, a block that neither returns from its home method nor refers to thisContext, also in its nested blocks, is created without an outerContext, so that it does not keep its home context alive.  Methods have to be recompiled for a change to take effect.'
		type: #Boolean>
	^EnforceFullBlockClosureOuterContext ifNil: [false]! !

!BlockNode class methodsFor: 'preferences' stamp: 'cb 11/27/2026 10:00'!
enforceFullBlockClosureOuterContext: aBoolean
	EnforceFullBlockClosureOuterContext := aBoolean! !

!BlockNode methodsFor: 'testing' stamp: 'cb 11/27/2026 10:00'!
accessesOuterContext
	"Answer if the receiver or a block nested in it refers to thisContext, which may reach the
	 outer contexts.  The arguments of a future send are not enumerated, so assume they do."
	self nodesDo:
		[:node|
		 (node isFutureNode
		  or: [node isVariableNode and: [node code = LdThisContext]]) ifTrue:
			[^true]].
	^false! !

!BlockNode methodsFor: 'testing' stamp: 'cb 11/27/2026 10:00'!
hasNonLocalReturn
	"Answer if the receiver or a block nested in it returns from the home method.
	 The arguments of a future send are not enumerated, so assume they do."
	self nodesDo:
		[:node|
		 (node isFutureNode or: [node class == ReturnNode]) ifTrue:
			[^true]].
	^false! !

!DebuggerMethodMapForClosureCompiledMethods methodsFor: 'private' stamp: 'cb 11/27/2026 10:00'!
copiedTempRefsFor: aClosure
	"Answer a pair of a name and a reference for each temp that aClosure copied, where the reference is the
	 index of its copied value, or a pair of the index of the copied temp vector holding it and its index there."
	| numArgs |
	blockExtentsToTempRefs ifNil:
		[blockExtentsToTempRefs := ((aClosure method holdsTempNames
										ifTrue: [aClosure method]
										ifFalse: [methodNode]) blockExtentsToTempsMap) ifNil: [Dictionary new].
		 (blockExtentsToTempRefs isKindOf: IdentityDictionary) ifTrue:
			[blockExtentsToTempRefs := Dictionary withAll: blockExtentsToTempRefs associations].
		 startKeysToTempRefs := self newBlockStartMap].
	numArgs := aClosure numArgs.
	^Array streamContents:
		[:stream|
		 (blockExtentsToTempRefs
			at: (self startKeysToBlockExtents at: aClosure method startKey ifAbsent: [^#()])
			ifAbsent: [#()]) do:
				[:pair| | ref slot vector |
				 ref := pair last.
				 slot := (ref isArray ifTrue: [ref first] ifFalse: [ref]).
				 (slot isInteger and: [slot between: numArgs + 1 and: numArgs + aClosure numCopiedValues]) ifTrue:
					[slot := slot - numArgs.
					 ref isArray
						ifTrue:
							[vector := aClosure basicAt: slot.
							 ((thisContext objectClass: vector) == Array and: [ref last between: 1 and: vector size]) ifTrue:
								[stream nextPut: {pair first. {slot. ref last}}]]
						ifFalse: [stream nextPut: {pair first. slot}]]]]! !

!BlockClosureInspector methodsFor: 'private' stamp: 'cb 11/27/2026 10:00'!
tempVarNames

	^ tempVarNames ifNil: [tempVarNames := self object outerContext
		ifNil: [(self debuggerMap copiedTempRefsFor: self object) collect: [:pair | pair first]]
		ifNotNil: [:outerContext | self debuggerMap tempNamesForContext: outerContext]]! !

!BlockClosureInspector methodsFor: 'fields - streaming' stamp: 'cb 11/27/2026 10:00'!
streamBindingsOn: aStream
	
	| compiledCode instNames tempNames |
	self flag: #decompile. "mt: Use #to: and #do: instead of #to:do: to avoid inlining to preserve bindings in enumeration block for later decompilation. See InspectorField."

	(1 to: (instNames := self instVarNames) size) do: [:index |
		aStream nextPut: ((self newFieldForType: #instVar key: index)
				name: ('[[[{1}]]]' format: {instNames at: index});
				valueGetter: [:closure | closure receiver instVarAt: index];
				valueSetter: [:closure :value | closure receiver instVarAt: index put: value];
				yourself)].
	
	self object outerContext ifNotNil: [
	tempNames := self tempVarNames.
	"No need to show closured bindings from outerContext. The important temps are already covered in the indexed fields below."
	(1 to: tempNames size - self object basicSize) do: [:index |
		aStream nextPut: ((self newFieldForType: #tempVar key: index)
				name: ('[[{1}]]' format: {tempNames at: index});
				valueGetter: [:closure | closure outerContext namedTempAt: index];
				valueSetter: [:closure :value | closure outerContext namedTempAt: index put: value];
				yourself)]].
			
	(1 to: (compiledCode := self object method) numLiterals) do: [:index |
		| literal |
		literal := compiledCode literalAt: index.
		literal isVariableBinding ifTrue: [ 		
			aStream nextPut: ((self newFieldForType: #tempVar key: index)
				name: ('[{1}]' format: {literal key});
				valueGetter: [:closure | (closure method literalAt: index) value];
				valueSetter: [:closure :value | (closure method literalAt: index) value: value];
				yourself)]].

	self object outerContext ifNil: [| refs |
	"Without an outerContext, the copied temps, also those in a copied temp vector."
	refs := self debuggerMap copiedTempRefsFor: self object.
	(1 to: refs size) do: [:index | | ref |
		ref := (refs at: index) last.
		aStream nextPut: ((self newFieldForType: #tempVar key: index)
				name: ('[{1}]' format: {(refs at: index) first});
				valueGetter: (ref isArray
					ifTrue: [[:closure | (closure basicAt: ref first) at: ref last]]
					ifFalse: [[:closure | closure basicAt: ref]]);
				valueSetter: (ref isArray
					ifTrue: [[:closure :value | (closure basicAt: ref first) at: ref last put: value]]
					ifFalse: [[:closure :value | closure basicAt: ref put: value]]);
				yourself)]] ifNotNil: [
	(1 to: self object basicSize) do: [:index |
		aStream nextPut: ((self newFieldForType: #tempVar key: index)
				name: ('[{1}]' format: {tempNames at: index + tempNames size - self object basicSize});
				valueGetter: [:closure | closure basicAt: index];
				valueSetter: [:closure :value | closure basicAt: index put: value];
				yourself)]].
		
"See commentary in #doItReceiver. No need to expose the closured 'self' here because there is already the #receiver instVar.

fieldReceiver
	^ (self newFieldForType: #tempVar key: #receiver)
		name: '[self]';
		valueGetter: [:obj | obj receiver];
		valueSetter: [:obj :value | obj receiver: value];
		yourself
"! !

!InspectorField class methodsFor: 'support' stamp: 'cb 11/27/2026 10:00'!
generateExpressionFrom: aBlock argumentNames: argumentNames

	| blockNode arguments variables receiver context |
	self flag: #experimental.
	blockNode := aBlock decompile veryDeepCopy. "some literals are singletons, see #becomeForward: below"
	arguments := blockNode arguments collect: #name.
	variables := Dictionary new.
	variables
		at: #true put: true;
		at: #false put: false;
		at: #nil put: nil.
	receiver := aBlock receiver.
	context := aBlock outerContext ifNil: [thisContext].
	(context objectClass: receiver) allInstVarNames
		withIndexDo: [:clsName :index |
			variables at: clsName put: (context object: receiver instVarAt: index)].
	aBlock outerContext
		ifNil: [
			(aBlock method debuggerMap copiedTempRefsFor: aBlock) do: [:pair |
				variables at: pair first put: (pair last isArray
					ifTrue: [(aBlock basicAt: pair last first) at: pair last last]
					ifFalse: [aBlock basicAt: pair last])]]
		ifNotNil: [
			context tempNames
				withIndexDo: [:tmpName :index |
					variables at: tmpName put: (context namedTempAt: index)]].
	blockNode nodesDo: [:node |
		self flag: #ct. "Should we introduce #nodesCollect: instead of using dangerous #becomeForward:?"
		{
			[node isVariableNode not].
			[| argumentIndex |
			argumentIndex := arguments indexOf: node name.
			argumentIndex isZero
				ifFalse: [node name: (argumentNames at: argumentIndex)];
				not].
			[blockNode arguments includes: node]. "nodes that were already renamed"
			[variables at: node name
				ifPresent: [:value |
					value isLiteral
						ifTrue: [node becomeForward: (LiteralNode new key: value)];
						yourself]
				ifAbsent: [^ nil]].
		} detect: #value ifNone: [^ nil]].
	^ String streamContents: [:stream |
		blockNode
			printStatementsOn: stream
			indent: 0].! !

!Debugger methodsFor: 'accessing' stamp: 'cb 11/27/2026 10:00'!
contents: aText notifying: aController
	"Accept new method source of the selected context."

	| selector classOfMethod category ctxt newMethod |
	self hasContextSelected ifFalse: [^ false].
	
	"First, handle some edge cases"
	selector := self selectedClass newParser parseSelector: aText.
	"selector isDoIt ifTrue: [
		currentCompiledMethod := self compileDoIt: aText]."
	self flag: #todo. "ct: Recompile doIt method *without* creating method litters!! See Compiler>>#evaluateCue:ifFail:."
	selector = self selectedMessageName ifFalse: [
		"Different message compiled, delegating to super"
		^ super contents: aText notifying: aController].
	
	self selectedContext isClosureContext ifTrue: [
		"If we are in a block context, we need to rewind the stack before ."
		| home |
		home := self selectedContext activeHome.
		(home isNil or: [home isClosureContext]) ifTrue: [
			home := interruptedProcess ifNotNil: [:process |
				(process synchronousHomeOf: self selectedContext) ifNotNil: [:context |
					(context isClosureContext not and: [self selectedContext hasSender: context]) ifTrue: [context]]]].
		home ifNil: [
			(self confirm: 'Method for block not found on stack, can''t edit and continue. Update method anyway?' translated) ifFalse: [
				^ false].
			^ (super contents: aText notifying: aController) = true
				ifTrue: [
					contents := nil. self contentsChanged.
					self inform: 'Method was updated, but cannot revert the stack to it.' translated];
				yourself].
		(self confirm: 'I will have to revert to the method from\which this block originated. Is that OK?' translated withCRs) ifFalse: [
			^ false].
		
		self resetContext: home changeContents: false.
		"N.B. Only reset the contents if the compilation succeeds. If contents would be reset when compilation fails, both compiler error message and modifications were lost."
		^ (self contents: aText notifying: aController) = true
			ifTrue: [self contentsChanged];
			yourself].
	
	classOfMethod := self selectedClass.
	category := self selectedMessageCategoryName.
	
	"Do the actual compilation"
	selector := classOfMethod
		compile: aText
		classified: category
		notifying: aController.
	selector ifNil: [^ false]. "compilation cancelled"
	
	"Update views"
	contents := aText.
	newMethod := classOfMethod compiledMethodAt: selector.
	newMethod isQuick ifTrue: [
		self cutBackExecutionToSenderContext].
	ctxt := interruptedProcess popTo: self selectedContext.
	ctxt == self selectedContext
		ifFalse: [self inform: 'Method saved, but current context unchanged\because of unwind error. Click OK to see error' translated withCRs]
		ifTrue: [
			newMethod isQuick ifFalse: [
				interruptedProcess restartTopWith: newMethod.
				ctxt := self stepToStatement].
			contextVariablesInspector object: nil].
	self resetContext: ctxt.
	
	Project current addDeferredUIMessage: [
		self changed: #contentsSelection].
	^ true! !

!Debugger methodsFor: 'private - stepping' stamp: 'cb 11/27/2026 10:00'!
basicStepIntoBlock

	| currentContext newContext previousContext |
	currentContext := self selectedContext.
	
	self
		handleLabelUpdatesIn:
			[newContext := interruptedProcess stepToHome: currentContext]
		whenExecuting: self selectedContext.
	interruptedProcess ifNil: [self shouldNotStep. ^ newContext].
	
	previousContext := interruptedProcess suspendedContext.
	newContext := self stepToStatement.
	
	 "Handle any abort message sends from #stepToSendOrReturn by further advancing the process."
	[(previousContext isDead not and: [(newContext hasHome: previousContext livingHome) not
		and: [(interruptedProcess synchronousHomeOf: newContext) ~~ (interruptedProcess synchronousHomeOf: previousContext)]])
		and:
			[| shouldHalt |
			 shouldHalt := self
				handleLabelUpdatesIn:
					[newContext := interruptedProcess stepToHome: previousContext]
				whenExecuting: newContext.
			 newContext := self stepToStatement.
			 shouldHalt not]]
		whileTrue.
	
	^ newContext! !

!SystemNavigation methodsFor: 'query' stamp: 'cb 11/27/2026 10:00'!
unusedBlocks
	"Answer all methods that contain a block that is not used (not
	 sent a message, returned, passed as an argument, or assigned)."
	"SystemNavigation new unusedBlocks"
	"SystemNavigation new
		browseMessageList: SystemNavigation new unusedBlocks
		name: 'unused blocks'"

	^self allMethodsSelect:
		[:m|
		(InstructionStream on: m)
			scanForInstructionSequence:
				[:a :b|
				(#(pushClosureCopyNumCopiedValues:numArgs:blockSize: pushFullClosure:numCopied: pushFullClosure:numCopied:receiverOnStack:ignoreOuterContext:) includes: a selector)
				and: [b selector == #doPop]]]! !

!BlockNode methodsFor: 'code generation' stamp: 'cb 11/27/2026 10:00'!
emitCodeForFullBlockValue: stack encoder: encoder
	copiedValues do:
		[:copiedValue| copiedValue emitCodeForValue: stack encoder: encoder].
	closureCreationNode pc: encoder nextPC.
	encoder
		genPushFullClosure: closureCreationNode index
		numCopied: copiedValues size
		receiverOnStack: false
		ignoreOuterContext: (self class enforceFullBlockClosureOuterContext not
								and: [self hasNonLocalReturn not
								and: [self accessesOuterContext not]]).
	stack
		pop: copiedValues size;
		push: 1! !
