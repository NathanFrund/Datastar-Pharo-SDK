Class {
	#name : 'DatastarGeneratorTest',
	#superclass : 'TestCase',
	#instVars : [
		'generator',
		'stream'
	],
	#category : 'Datastar-Tests',
	#package : 'Datastar-Tests'
}

{ #category : 'running' }
DatastarGeneratorTest >> setUp [
    stream := WriteStream on: String new.
    generator := DatastarGenerator on: stream.
]

{ #category : 'tests' }
DatastarGeneratorTest >> testChaining [
    generator 
        patchElements: '<div>First</div>';
        patchSignals: { #count -> 1 } asDictionary;
        keepAlive.
    self assert: (stream contents includesSubstring: 'First').
    self assert: (stream contents includesSubstring: '"count":1').
    self assert: (stream contents includesSubstring: ': keep-alive').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testExecuteScript [
    generator executeScript: 'console.log("test")'.
    self assert: (stream contents includesSubstring: 'console.log("test")').
    self assert: (stream contents includesSubstring: 'data-effect="el.remove()"').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testExecuteScriptBasic [
    | stream |
    stream := WriteStream on: String new.
    generator := DatastarGenerator on: stream.
    
    generator executeScript: 'console.log("test")'.
    
    self assert: (stream contents includesSubstring: 'event: datastar-patch-elements').
    self assert: (stream contents includesSubstring: 'mode append').
    self assert: (stream contents includesSubstring: 'selector body').
    self assert: (stream contents includesSubstring: 'console.log("test")').
    self assert: (stream contents includesSubstring: 'data-effect="el.remove()"').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testExecuteScriptChaining [
    | stream |
    stream := WriteStream on: String new.
    generator := DatastarGenerator on: stream.
    
    generator 
        executeScript: 'console.log("first")';
        executeScript: 'console.log("second")'.
    
    self assert: (stream contents includesSubstring: 'console.log("first")').
    self assert: (stream contents includesSubstring: 'console.log("second")').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testExecuteScriptWithOptions [
    | stream |
    stream := WriteStream on: String new.
    generator := DatastarGenerator on: stream.
    
    generator executeScript: 'console.log("test")' options: { #autoRemove -> false } asDictionary.
    
    self assert: (stream contents includesSubstring: 'event: datastar-patch-elements').
    self assert: (stream contents includesSubstring: 'mode append').
    self assert: (stream contents includesSubstring: 'selector body').
    self assert: (stream contents includesSubstring: 'console.log("test")').
    self deny: (stream contents includesSubstring: 'data-effect').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testKeepAlive [
    generator keepAlive.
    self assert: (stream contents includesSubstring: ': keep-alive').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testPatchElements [
    generator patchElements: '<div id="test">Hello</div>'.
    self assert: (stream contents includesSubstring: 'event: datastar-patch-elements').
    self assert: (stream contents includesSubstring: 'elements <div id="test">Hello</div>').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testPatchSignals [
    generator patchSignals: { #counter -> 42 } asDictionary.
    self assert: (stream contents includesSubstring: 'event: datastar-patch-signals').
    self assert: (stream contents includesSubstring: '"counter":42').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testRemoveElements [
    generator removeElements: '.old-class'.
    self assert: (stream contents includesSubstring: 'mode remove').
    self assert: (stream contents includesSubstring: 'selector .old-class').
]

{ #category : 'tests' }
DatastarGeneratorTest >> testSafeWriteCatchesError [
    "Should not crash"
    generator safeWrite: [ 
        generator patchElements: '<div>test</div>' ].
    self assert: true.
]

{ #category : 'tests' }
DatastarGeneratorTest >> testWriteAfterStreamClosed [
    stream close.
    generator safeWrite: [
        generator patchElements: '<div>test</div>' ].
    self assert: true.
]
