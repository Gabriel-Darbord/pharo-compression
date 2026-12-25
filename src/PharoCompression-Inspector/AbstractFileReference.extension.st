Extension { #name : 'AbstractFileReference' }

{ #category : '*PharoCompression-Inspector' }
AbstractFileReference >> inspectionCompression: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Compression'>
	^ (CompressionReport onFile: self) inspectionParts: aBuilder
]

{ #category : '*PharoCompression-Inspector' }
AbstractFileReference >> inspectionCompressionContext: aContext [
	"To read a larger file here would take too long."

	aContext active:
		(self isFile and: [ (CompressionFormat formatOfFileNamed: self basename) isNotNil and: [ self size <= (1 << 24) ] ])
]
