"
I am a specialized `ZnEntity` designed to facilitate long-running Server-Sent Event (SSE) streams within the Zinc HTTP framework.

While standard Zinc entities are often static (like strings or byte arrays), I represent a ""live"" response body. I act as a bridge between the Zinc server's low-level socket stream and the high-level `DatastarGenerator` logic.

### Responsibility
My primary role is to satisfy the Zinc protocol by providing a valid entity that:
1.  **Declares the SSE MIME Type**: I return `text/event-stream` so the browser initiates the correct handshake.
2.  **Handles Infinite Streaming**: I return `nil` for `contentLength`, signaling to Zinc and the client that the connection should remain open indefinitely.
3.  **Delegates Control**: I do not hold data; instead, I hold an `updateBlock`. When Zinc calls `#writeOn:`, I execute this block, passing it the raw socket stream to allow for real-time writes.

### Collaborators
* **ZnServer**: Calls my `#writeOn:` method during the response phase.
* **DatastarSSE**: Uses me to wrap user-defined streaming logic into a `ZnResponse`.
* **DatastarGenerator**: Typically receives the stream I provide to send formatted Datastar events.

### Usage
I am rarely instantiated directly by application code. Instead, use the factory method:

```smalltalk
entity := DatastarLiveEntity updateBlock: [ :stream | 
    ""Your streaming loop here""
    stream nextPutAll: 'data: Hello'; flush.
].
```

### Protocol Compliance
I am essential for preventing ""blocking"" behavior in Pharo. By handing the stream to a block, I allow the image to maintain the connection without requiring the entire response to be materialized in memory first.

"
Class {
	#name : 'DatastarLiveEntity',
	#superclass : 'Object',
	#instVars : [
		'updateBlock'
	],
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'accessing' }
DatastarLiveEntity class >> updateBlock: aBlock [
    ^ self new updateBlock: aBlock
]

{ #category : 'accessing' }
DatastarLiveEntity >> contentLength [
    ^ nil  "Important: infinite stream"
]

{ #category : 'accessing' }
DatastarLiveEntity >> contentType [
    "Return the base MIME type object"
    ^ ZnMimeType fromString: 'text/event-stream'
]

{ #category : 'accessing' }
DatastarLiveEntity >> updateBlock: aBlock [
    updateBlock := aBlock
]

{ #category : 'writing' }
DatastarLiveEntity >> writeOn: aStream [
    "Zinc calls this with the socket stream"
    updateBlock value: aStream
]
