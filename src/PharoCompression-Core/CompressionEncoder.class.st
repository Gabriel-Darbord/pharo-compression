"
I turn bytes into a compressed format. Each format that can be written has a subclass.

	encoder := Bzip2 encoder.
	encoder next: 3 putAll: #[ 1 2 3 ] startingAt: 1.
	encoder finish.
	Bzip2 decompress: encoder output contents. ""#[ 1 2 3 ]""

A subclass implements three messages. `write:from:to:` takes the bytes, `writeWaiting` writes those that I still hold, so that a reader can have them, and `writeEnd` writes what comes last. The compressed bytes go to `output`, and whoever uses me takes them from there.
"
Class {
	#name : 'CompressionEncoder',
	#superclass : 'Object',
	#instVars : [
		'output',
		'isFinished'
	],
	#category : 'PharoCompression-Core-Writing',
	#package : 'PharoCompression-Core',
	#tag : 'Writing'
}

{ #category : 'private' }
CompressionEncoder >> checkNotFinished [

	isFinished ifTrue: [ self error: 'The end is written, so nothing can follow' ]
]

{ #category : 'writing' }
CompressionEncoder >> finish [
	"Write the end. A second time does nothing."

	isFinished ifTrue: [ ^ self ].
	self writeWaiting.
	self writeEnd.
	isFinished := true
]

{ #category : 'writing' }
CompressionEncoder >> flush [

	self checkNotFinished.
	self writeWaiting
]

{ #category : 'initialization' }
CompressionEncoder >> initialize [

	super initialize.
	output := CompressionOutput new.
	isFinished := false
]

{ #category : 'options' }
CompressionEncoder >> level: anInteger [
	"The format has checked that it has this level."

	self subclassResponsibility
]

{ #category : 'writing' }
CompressionEncoder >> next: count putAll: aByteArray startingAt: start [

	self checkNotFinished.
	(start < 1 or: [ start + count - 1 > aByteArray size ]) ifTrue: [ SubscriptOutOfBounds signalFor: start + count - 1 ].
	count > 0 ifTrue: [ self write: aByteArray from: start to: start + count - 1 ]
]

{ #category : 'accessing' }
CompressionEncoder >> output [

	^ output
]

{ #category : 'writing' }
CompressionEncoder >> write: aByteArray from: start to: end [
	"Take these bytes. I may keep some of them until there are more."

	self subclassResponsibility
]

{ #category : 'writing' }
CompressionEncoder >> writeEnd [

	self subclassResponsibility
]

{ #category : 'writing' }
CompressionEncoder >> writeWaiting [
	"Compress the bytes that I still hold."

	self subclassResponsibility
]
