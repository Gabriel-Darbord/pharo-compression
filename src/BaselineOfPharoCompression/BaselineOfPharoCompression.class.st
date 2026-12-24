"
I load PharoCompression.

	Metacello new
		baseline: 'PharoCompression';
		repository: 'github://Gabriel-Darbord/pharo-compression:main/src';
		load

The group `default` holds the three formats. Each format is also a group of its own.
"
Class {
	#name : 'BaselineOfPharoCompression',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfPharoCompression',
	#package : 'BaselineOfPharoCompression'
}

{ #category : 'baselines' }
BaselineOfPharoCompression >> baseline: spec [

	<baseline>
	spec for: #common do: [
			self
				projects: spec;
				packages: spec;
				groups: spec ]
]

{ #category : 'baselines' }
BaselineOfPharoCompression >> groups: spec [

	spec
		group: 'snappy' with: #( 'PharoCompression-Snappy' );
		group: 'bzip2' with: #( 'PharoCompression-Bzip2' );
		group: 'xz' with: #( 'PharoCompression-Xz' );
		group: 'default' with: #( 'snappy' 'bzip2' 'xz' );
		group: 'tar' with: #( 'PharoCompression-Tar' );
		group: 'avro' with: #( 'PharoCompression-Avro' );
		group: 'tests' with: #( 'PharoCompression-Tests' 'PharoCompression-Tar-Tests' );
		group: 'avro-tests' with: #( 'PharoCompression-Avro-Tests' );
		group: 'all' with: #( 'default' 'tar' 'avro' 'tests' 'avro-tests' 'PharoCompression-Checks' )
]

{ #category : 'baselines' }
BaselineOfPharoCompression >> packages: spec [

	#( 'Snappy' 'Bzip2' 'Xz' 'Tar' ) do: [ :name |
		spec package: 'PharoCompression-' , name with: [ spec requires: #( 'PharoCompression-Core' ) ] ].
	spec
		package: 'PharoCompression-Core';
		package: 'PharoCompression-Avro' with: [ spec requires: #( 'Avro' 'default' ) ];
		package: 'PharoCompression-Tests' with: [ spec requires: #( 'default' ) ];
		package: 'PharoCompression-Tar-Tests' with: [ spec requires: #( 'tar' 'default' ) ];
		package: 'PharoCompression-Avro-Tests' with: [ spec requires: #( 'avro' ) ];
		package: 'PharoCompression-Checks' with: [ spec requires: #( 'default' ) ]
]

{ #category : 'baselines' }
BaselineOfPharoCompression >> projects: spec [
	"The group Core of Avro has only the package Avro."

	spec baseline: 'Avro' with: [
			spec
				repository: 'github://Gabriel-Darbord/pharo-avro:376691f1491a72e24cc2907d2d6f7a6b6eef4745/src';
				loads: #( 'Core' ) ]
]
