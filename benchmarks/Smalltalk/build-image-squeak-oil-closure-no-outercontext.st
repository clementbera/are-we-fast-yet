FileStream startUp: true.

[| patchDir warnings |
Utilities setAuthorInitials: 'SomLoader'.

patchDir := (FileDirectory on: (FileDirectory dirPathFor: (FileDirectory default fullNameFor: Smalltalk documentPath)))
	directoryNamed: 'oil-patches'.

warnings := ExceptionSet new.
#(Warning ShadowedVariableNotification UnhandledWarning) do: [:name |
	(Smalltalk at: name ifAbsent: [nil]) ifNotNil: [:cls | warnings := warnings , cls]].

[[FileStream stdout println: '== Applying Oil image patches'.
#('fast-string-primitives.st' 'fast-context-receiver-class.st' 'closure-no-outercontext.st') do: [:patch |
	FileStream stdout println: '   filing in ', patch.
	(patchDir readOnlyFileNamed: patch) fileIn].

BlockNode enforceFullBlockClosureOuterContext: false.

FileStream stdout println: '== Removing methodDict aliases before recompileAll'.
Time class methodDict removeKey: #primUTCMicrosecondsClock ifAbsent: [].
SmallInteger methodDict removeKey: #'&' ifAbsent: [].
SmallInteger methodDict removeKey: #'%' ifAbsent: [].
FileDirectory class methodDict removeKey: #delimiter ifAbsent: [].

FileStream stdout println: '== Recompiling all methods'.
Compiler recompileAll.

FileStream stdout println: '== Restoring methodDict aliases'.
Time class methodDict at: #primUTCMicrosecondsClock put: (Time class >> #utcMicrosecondClock).
SmallInteger methodDict at: #'&' put: (SmallInteger >> #bitAnd:).
SmallInteger methodDict at: #'%' put: (SmallInteger >> #\\).
FileDirectory class methodDict at: #delimiter put: (FileDirectory class >> #slash).
Time class flushCache.
SmallInteger flushCache.
FileDirectory class flushCache]
	valueSupplyingAnswer: true]
	on: warnings
	do: [:ex | ex resume: true].

FileStream stdout println: '== Save and Exit'.
Smalltalk saveAs: 'AWFY_Squeak_Oil_ClosureNoOuterContext'.

] on: Error do: [:e |
	FileStream stderr nextPutAll: e printString; cr; flush.
	Smalltalk exit: 1.
].

Project current addDeferredUIMessage: [
	Smalltalk snapshot: true andQuit: true].
