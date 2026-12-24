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
			spec
				package: 'PharoCompression-Core';
				package: 'PharoCompression-Snappy' with: [ spec requires: #( 'PharoCompression-Core' ) ];
				package: 'PharoCompression-Bzip2' with: [ spec requires: #( 'PharoCompression-Core' ) ];
				package: 'PharoCompression-Xz' with: [ spec requires: #( 'PharoCompression-Core' ) ];
				package: 'PharoCompression-Tests' with: [ spec requires: #( 'default' ) ].
			spec
				group: 'snappy' with: #( 'PharoCompression-Snappy' );
				group: 'bzip2' with: #( 'PharoCompression-Bzip2' );
				group: 'xz' with: #( 'PharoCompression-Xz' );
				group: 'default' with: #( 'snappy' 'bzip2' 'xz' );
				group: 'tests' with: #( 'PharoCompression-Tests' );
				group: 'all' with: #( 'default' 'tests' ) ]
]
