"
A refused format request: an unknown or unsafe option, a preview of an older text, two previews of the same lines, or a table without lines of its own. The document keeps its text. Invalid TOML signals TOMLParseError instead.

[ TOMLFormatStyle new at: 'reorder_arrays' put: 'true' ] on: TOMLFormatError do: [ :error | error messageText ].
"
Class {
	#name : 'TOMLFormatError',
	#superclass : 'Error',
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}
