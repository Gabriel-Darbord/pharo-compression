"
I load PharoCompression.

	Metacello new
		baseline: 'PharoCompression';
		repository: 'github://Gabriel-Darbord/pharo-compression:main/src';
		load

The group `default` holds the three formats and their page in the inspector. My groups are:

- `snappy`, `bzip2`, `xz`: one format alone. `xz` has `.lzma` and `.lz` too.
- `inspector`: the page with the parts of a file.
- `tar`: a reader for tar archives.
- `avro`: the codecs for pharo-avro. It loads the package Avro.
- `tests`, `avro-tests`: the tests.
- `all`: everything, with the comparison and the measurements.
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
		group: 'inspector' with: #( 'PharoCompression-Inspector' );
		group: 'default' with: #( 'snappy' 'bzip2' 'xz' 'inspector' );
		group: 'tar' with: #( 'PharoCompression-Tar' );
		group: 'avro' with: #( 'PharoCompression-Avro' );
		group: 'tests' with: #( 'PharoCompression-Tests' 'PharoCompression-Tar-Tests' 'PharoCompression-Inspector-Tests' );
		group: 'avro-tests' with: #( 'PharoCompression-Avro-Tests' );
		group: 'all' with: #( 'default' 'tar' 'avro' 'tests' 'avro-tests' 'PharoCompression-Checks' )
]

{ #category : 'baselines' }
BaselineOfPharoCompression >> packages: spec [

	#( 'Snappy' 'Bzip2' 'Xz' 'Tar' 'Inspector' ) do: [ :name |
		spec package: 'PharoCompression-' , name with: [ spec requires: #( 'PharoCompression-Core' ) ] ].
	spec
		package: 'PharoCompression-Core';
		package: 'PharoCompression-Avro' with: [ spec requires: #( 'Avro' 'snappy' 'bzip2' 'xz' ) ];
		package: 'PharoCompression-Tests' with: [ spec requires: #( 'default' ) ];
		package: 'PharoCompression-Inspector-Tests' with: [ spec requires: #( 'default' ) ];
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
