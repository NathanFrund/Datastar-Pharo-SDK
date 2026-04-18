Class {
	#name : 'DatastarSSETest',
	#superclass : 'TestCase',
	#category : 'Datastar-Tests',
	#package : 'Datastar-Tests'
}

{ #category : 'tests' }
DatastarSSETest >> testExecuteScript [
    | result |
    result := DatastarSSE executeScript: 'console.log("test")'.
    self assert: (result includesSubstring: 'script').
    self assert: (result includesSubstring: 'console.log').
    self assert: (result includesSubstring: 'data-effect="el.remove()"').
]

{ #category : 'tests' }
DatastarSSETest >> testExecuteScriptBasic [
    | result |
    result := DatastarSSE executeScript: 'console.log("test")'.
    self assert: (result includesSubstring: 'event: datastar-patch-elements').
    self assert: (result includesSubstring: 'mode append').
    self assert: (result includesSubstring: 'selector body').
    self assert: (result includesSubstring: 'elements <script').
    self assert: (result includesSubstring: 'console.log("test")').
    self assert: (result includesSubstring: 'data-effect="el.remove()"').
]

{ #category : 'tests' }
DatastarSSETest >> testExecuteScriptMultiline [
    | result |
    result := DatastarSSE executeScript: 'console.log("line1");\nconsole.log("line2");'.
    self assert: (result includesSubstring: 'console.log("line1")').
    self assert: (result includesSubstring: 'console.log("line2")').
]

{ #category : 'tests' }
DatastarSSETest >> testExecuteScriptWithAttributes [
    | result |
    result := DatastarSSE executeScript: 'console.log("test")' options: { 
        #autoRemove -> false. 
        #attributes -> { 'data-foo="bar"' } 
    } asDictionary.
    self assert: (result includesSubstring: 'data-foo="bar"').

]

{ #category : 'tests' }
DatastarSSETest >> testExecuteScriptWithAutoRemoveFalse [
    | result |
    result := DatastarSSE executeScript: 'console.log("test")' autoRemove: false.
    self deny: (result includesSubstring: 'data-effect').

]

{ #category : 'tests' }
DatastarSSETest >> testExecuteScriptWithOptions [
    | result |
    result := DatastarSSE executeScript: 'console.log("test")' options: { 
        #autoRemove -> false. 
        #attributes -> { 'data-foo="bar"' } 
    } asDictionary.
    self assert: (result includesSubstring: 'data-foo="bar"').
    self deny: (result includesSubstring: 'data-effect="el.remove()"').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchElementsBasic [
    | result |
    result := DatastarSSE patchElements: '<div>test</div>'.
    self assert: (result includesSubstring: 'event: datastar-patch-elements').
    self assert: (result includesSubstring: 'data: elements <div>test</div>').
    self assert: (result endsWith: String crlf, String crlf).
]

{ #category : 'tests' }
DatastarSSETest >> testPatchElementsEmpty [
    | result |
    result := DatastarSSE patchElements: ''.
    self deny: (result includesSubstring: 'data: elements').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchElementsMultiline [
    | result lines |
    result := DatastarSSE patchElements: '<div>', String lf, '  <span>inner</span>', String lf, '</div>'.
    lines := result lines.
    self assert: (lines anySatisfy: [ :line | line = 'data: elements <div>' ]).
    self assert: (lines anySatisfy: [ :line | line = 'data: elements   <span>inner</span>' ]).
    self assert: (lines anySatisfy: [ :line | line = 'data: elements </div>' ]).
]

{ #category : 'tests' }
DatastarSSETest >> testPatchElementsWithMode [

	| result |
	result := DatastarSSE
		          patchElements: '<div>test</div>'
		          mode: 'append'
		          selector: '#target'.
	self assert: (result includesSubstring: 'mode append')
]

{ #category : 'tests' }
DatastarSSETest >> testPatchElementsWithSelector [
    | result |
    result := DatastarSSE patchElements: '<div>test</div>' selector: '#target'.
    self assert: (result includesSubstring: 'selector #target').
    self assert: (result includesSubstring: 'elements <div>test</div>').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignals [
    | result dict |
    dict := { #counter -> 42. #status -> 'ok' } asDictionary.
    result := DatastarSSE patchSignals: dict.
    self assert: (result includesSubstring: 'event: datastar-patch-signals').
    self assert: (result includesSubstring: '"counter":42').
    self assert: (result includesSubstring: '"status":"ok"').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignalsBasic [
    | result dict |
    dict := { #counter -> 42. #status -> 'ok' } asDictionary.
    result := DatastarSSE patchSignals: dict.
    self assert: (result includesSubstring: 'event: datastar-patch-signals').
    self assert: (result includesSubstring: '"counter":42').
    self assert: (result includesSubstring: '"status":"ok"').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignalsEmpty [
    | result |
    result := DatastarSSE patchSignals: Dictionary new.
    self assert: (result includesSubstring: 'signals {}').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignalsNested [
    | result dict |
    dict := { 
        #user -> { #name -> 'Alice'. #age -> 30 } asDictionary.
    } asDictionary.
    result := DatastarSSE patchSignals: dict.
    self assert: (result includesSubstring: '"name":"Alice"').
    self assert: (result includesSubstring: '"age":30').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignalsOnlyIfMissing [
    | result |
    result := DatastarSSE patchSignals: { #theme -> 'dark' } asDictionary onlyIfMissing: true.
    self assert: (result includesSubstring: 'onlyIfMissing true').
]

{ #category : 'tests' }
DatastarSSETest >> testPatchSignalsWithDateAndTime [
    | result dict |
    dict := { #timestamp -> (DateAndTime year: 2024 month: 1 day: 1) } asDictionary.
    result := DatastarSSE patchSignals: dict.
    self assert: (result includesSubstring: '2024-01-01').
]

{ #category : 'tests' }
DatastarSSETest >> testRemoveElements [
    | result |
    result := DatastarSSE removeElements: '.old-class'.
    self assert: (result includesSubstring: 'mode remove').
    self assert: (result includesSubstring: 'selector .old-class').
    self deny: (result includesSubstring: 'data: elements').
]
