"
I undo a filter for machine code. Programs call the same address from many places, but the instruction has the distance to it, which is different each time. The filter stores the address itself, and I compute the distance again. Each kind of processor has a subclass.

`position` is the place of the first byte of `buffer`, as the processor counts it. Addresses have 32 bits. A file can say with which number they begin, but the program xz never does it by itself.

My subclasses follow the filters of liblzma, by Igor Pavlov and Lasse Collin, which are under the licence 0BSD.
"
Class {
	#name : 'XzCodeFilter',
	#superclass : 'XzFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'testing' }
XzCodeFilter class >> acceptsProperties: aByteArray [
	"Nothing, or the number at which addresses begin."

	^ aByteArray isEmpty or: [ aByteArray size = 4 and: [ (aByteArray uint32AtOffset: 0) \\ self alignment = 0 ] ]
]

{ #category : 'accessing' }
XzCodeFilter class >> alignment [
	"Instructions begin at a multiple of this."

	^ self subclassResponsibility
]

{ #category : 'testing' }
XzCodeFilter class >> isAbstract [

	^ self == XzCodeFilter
]

{ #category : 'initialization' }
XzCodeFilter >> setProperties: aByteArray [

	aByteArray ifNotEmpty: [ position := aByteArray uint32AtOffset: 0 ]
]
