FileStream startUp: true.

[| patchDir warnings |
Utilities setAuthorInitials: 'SomLoader'.

patchDir := (FileDirectory on: (FileDirectory dirPathFor: (FileDirectory default fullNameFor: Smalltalk documentPath)))
	directoryNamed: 'oil-patches'.

warnings := ExceptionSet new.
#(Warning ShadowedVariableNotification UnhandledWarning) do: [:name |
	(Smalltalk at: name ifAbsent: [nil]) ifNotNil: [:cls | warnings := warnings , cls]].

FileStream stdout println: '== Applying fast string primitives'.
[[(patchDir readOnlyFileNamed: 'fast-string-primitives.st') fileIn]
	valueSupplyingAnswer: true]
	on: warnings
	do: [:ex | ex resume: true].

FileStream stdout println: '== Save and Exit'.
Smalltalk saveAs: 'AWFY_Squeak_Oil'.

] on: Error do: [:e |
	FileStream stderr nextPutAll: e printString; cr; flush.
	Smalltalk exit: 1.
].

Project current addDeferredUIMessage: [
	Smalltalk snapshot: true andQuit: true].
