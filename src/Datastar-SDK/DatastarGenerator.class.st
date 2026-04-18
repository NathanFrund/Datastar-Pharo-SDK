"
I provide a clean, fluent interface for sending Datastar SSE events.

Example usage:

    generator := DatastarGenerator on: socketStream.
    generator 
        patchElements: htmlFragment;
        patchSignals: signalsDict;
        executeScript: 'console.log(""Hello from Pharo"")'.

See DatastarSSE for the low-level implementation.
"
Class {
	#name : 'DatastarGenerator',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'instance creation' }
DatastarGenerator class >> on: aSocketStream [
	^ self new stream: aSocketStream
]

{ #category : 'public api' }
DatastarGenerator >> executeScript: jsCode [
	^ self executeScript: jsCode options: Dictionary new
]

{ #category : 'public api' }
DatastarGenerator >> executeScript: jsCode options: optionsDict [
    | scriptHtml effect attrs mergedOptions |
    effect := (optionsDict at: #autoRemove ifAbsent: [ true ])
        ifTrue: [ ' data-effect="el.remove()"' ]
        ifFalse: [ '' ].
    
    attrs := (optionsDict at: #attributes ifAbsent: [ #() ]) 
        inject: '' into: [ :s :attr | s , ' ' , attr ].
    
    scriptHtml := '<script type="application/javascript"', effect, attrs, '>', jsCode, '</script>'.
    
    "Merge dictionaries using , operator"
    mergedOptions := { 
        #mode -> 'append'. 
        #selector -> 'body' 
    } asDictionary , optionsDict.
    
    self patchElements: scriptHtml options: mergedOptions
]

{ #category : 'handling' }
DatastarGenerator >> handleDisconnect: ex [
    "Called when client disconnects"
    Transcript show: 'SSE client disconnected: ', ex description; cr.
    "Don't re-raise - just exit gracefully"
]

{ #category : 'handling' }
DatastarGenerator >> handleSocketError: ex [
    "Called on socket errors"
    Transcript show: 'Socket error: ', ex description; cr.
    "Attempt to recover or close cleanly"
    [ stream close ] on: Error do: [ ].
]

{ #category : 'public api' }
DatastarGenerator >> keepAlive [
    stream nextPutAll: ': keep-alive'; nextPutAll: String crlf; nextPutAll: String crlf.
    stream flush
]

{ #category : 'public api' }
DatastarGenerator >> patchElements: htmlFragment [
    self safeWrite: [
        self patchElements: htmlFragment options: Dictionary new ]
]

{ #category : 'public api' }
DatastarGenerator >> patchElements: htmlFragment options: aDictionary [
    | lines mode namespace selector |
    lines := OrderedCollection new.
    
    "Optional selector"
    selector := aDictionary at: #selector ifAbsent: [ nil ].
    selector ifNotNil: [ lines add: 'selector ', selector ].
    
    "Mode (default outer)"
    mode := aDictionary at: #mode ifAbsent: [ 'outer' ].
    mode ~= 'outer' ifTrue: [ lines add: 'mode ', mode ].
    
    "View transition"
    (aDictionary at: #useViewTransition ifAbsent: [ false ]) ifTrue: [
        lines add: 'useViewTransition true' ].
    
    "Namespace (default html)"
    namespace := aDictionary at: #namespace ifAbsent: [ 'html' ].
    namespace ~= 'html' ifTrue: [ lines add: 'namespace ', namespace ].
    
    "Elements lines - omitted for remove mode"
    (mode ~= 'remove' and: [ htmlFragment notNil and: [ htmlFragment notEmpty ] ]) ifTrue: [
        htmlFragment linesDo: [ :line |
            lines add: 'elements ', line ] ].
    
    self sendEvent: 'datastar-patch-elements' 
        withDataLines: lines 
        options: aDictionary
]

{ #category : 'public api' }
DatastarGenerator >> patchSignals: signals [
	^ self patchSignals: signals options: Dictionary new
]

{ #category : 'public api' }
DatastarGenerator >> patchSignals: signals options: optionsDict [
    "Delegate to DatastarSSE for safe JSON handling and correct formatting"
    | eventString |
    eventString := DatastarSSE patchSignals: signals options: optionsDict.
    stream nextPutAll: eventString.
    stream flush
]

{ #category : 'public api' }
DatastarGenerator >> removeElements: selector [
	self patchElements: nil 
		options: (Dictionary with: #mode -> 'remove' with: #selector -> selector)
]

{ #category : 'error handling' }
DatastarGenerator >> safeWrite: aBlock [
    "Write with error handling"
    [ aBlock value ]
        on: ConnectionClosed, SocketError, Error
        do: [ :ex |
            self handleDisconnect: ex.
            ^ self ]
]

{ #category : 'core' }
DatastarGenerator >> sendEvent: eventType withDataLines: dataLines options: optionsDict [
	"Low-level send - delegates to DatastarSSE"
	| eventString |
	eventString := DatastarSSE 
		sendEvent: eventType 
		withDataLines: dataLines 
		options: optionsDict.
	
	stream nextPutAll: eventString.
	stream flush
]

{ #category : 'accessing' }
DatastarGenerator >> stream: aSocketStream [
	stream := aSocketStream
]
