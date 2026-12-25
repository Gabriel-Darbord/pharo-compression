Class {
	#name : 'CompressionCommentsTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'private' }
CompressionCommentsTest >> examplesIn: aString [

	| examples example |
	examples := OrderedCollection new.
	example := nil.
	aString linesDo: [ :line |
			(line beginsWith: String tab)
				ifTrue: [
						example ifNil: [ examples add: (example := OrderedCollection new) ].
						example add: line ]
				ifFalse: [ example := nil ] ].
	^ examples collect: [ :lines | String cr join: lines ]
]

{ #category : 'private' }
CompressionCommentsTest >> packages [
	"All packages of this repository that are loaded, without the one that needs files of the native tools."

	^ PackageOrganizer default packages select: [ :each |
		  (each name beginsWith: 'PharoCompression-') and: [ each name ~= 'PharoCompression-Checks' ] ]
]

{ #category : 'private' }
CompressionCommentsTest >> resultIn: aString [
	"The comment at the end of an example has the text that Pharo prints for the result. Answer nil if there is no such comment."

	| line |
	line := aString lines last.
	^ (line endsWith: '"') ifTrue: [ (line trimRight: [ :each | each = $" ]) copyAfterLast: $" ]
]

{ #category : 'private' }
CompressionCommentsTest >> run: aString of: aClass [
	"Like a playground, this declares the variables."

	| names code result |
	names := (aString allRegexMatches: '\b[a-z]\w* \:=') collect: [ :each | each allButLast: 3 ] as: Set.
	code := '| {1} | {2}' format: {
			        (' ' join: names).
			        aString }.
	result := [ Smalltalk compiler evaluate: code ]
		          on: Error
		          do: [ :error |
				          self fail: ('{1}: {2}' format: {
							           aClass name.
							           error description }) ].
	(self resultIn: aString) ifNotNil: [ :expected |
		self assert: (result printString reject: [ :each | each isSeparator ]) equals: (expected reject: [ :each | each isSeparator ]) ]
]

{ #category : 'tests' }
CompressionCommentsTest >> testEachClassHasAComment [

	self packages do: [ :package |
			package definedClasses do: [ :class |
				self assert: (class hasComment or: [ class inheritsFrom: TestCase ]) description: class name , ' has no comment' ] ]
]

{ #category : 'tests' }
CompressionCommentsTest >> testExamples [

	| count |
	count := 0.
	self packages do: [ :package |
			package definedClasses do: [ :class |
					(self examplesIn: class comment) do: [ :example |
							self run: example of: class.
							count := count + 1 ] ] ].
	self assert: count > 20
]
