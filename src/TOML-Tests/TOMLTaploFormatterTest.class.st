"
I hold the 35 formatter tests of Taplo 0.10.0, with their inputs, options and expected outputs.

TOMLTaploFixtures generates my tests from crates/taplo/src/tests/formatter.rs at commit 20a9145169437bb1a5629577094f20c01e83369b of https://github.com/tamasfe/taplo. Do not edit them by hand. The method comment gives the name of the original test. Two tests ask Taplo to reorder values: here they check that the formatter refuses.

TOMLTaploFormatterTest suite run.

The texts are under the MIT licence of Taplo, copyright (c) 2020 Ferenc Tamás. The file licenses/taplo.txt holds this licence.
"
Class {
	#name : 'TOMLTaploFormatterTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'asserting' }
TOMLTaploFormatterTest >> format: input with: options gives: expected [

	| formatter result |
	formatter := self formatterWith: options.
	result := formatter format: input withUnixLineEndings.
	self assert: result equals: expected withUnixLineEndings.
	self assert: (formatter preview: result) isClean
]

{ #category : 'asserting' }
TOMLTaploFormatterTest >> format: input with: options refuseToReorderTo: sorted [
	"Taplo changes the order here. Check that the option is refused, and that the formatter keeps the order without it."

	| kept result |
	self should: [ self formatterWith: options ] raise: TOMLFormatError.
	kept := options reject: [ :each | each key beginsWith: 'reorder_' ].
	result := (self formatterWith: kept) format: input withUnixLineEndings.
	self deny: result equals: sorted withUnixLineEndings.
	self assert: (self wordsIn: result) equals: (self wordsIn: input)
]

{ #category : 'private' }
TOMLTaploFormatterTest >> formatterWith: options [

	| style |
	style := TOMLFormatStyle new.
	options do: [ :each | style at: each key put: each value ].
	^ TOMLFormatter new
		  style: style;
		  yourself
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testAlignComments [
	"test_align_comments"

	self
		format: '
entry1 = "string"  # trailing comment
entry2 = "longer_string"  # trailing comment

my_array = [
  #Items
  "abc",  # comment
  "b", # Some comment
  "caa",    # This is special
 # comment
  # Other stuff
]
'
		with: { ('align_comments' -> 'true') }
		gives: '
entry1 = "string"        # trailing comment
entry2 = "longer_string" # trailing comment

my_array = [
  #Items
  "abc", # comment
  "b",   # Some comment
  "caa", # This is special
  # comment
  # Other stuff
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testAlignCompositeEntries [
	"align_composite_entries"

	self
		format: 'k1 = 1                                                      # 111
k2 = false                                                  # 222
k3 = "public"                                               # 333
k4 = ["/home/www", "/var/lib/www"] # 4444444444444444444444
k6 = {a="yes", table="yes"} # 4444444444444444444444
k5 = false                                                  # 555
'
		with: { ('align_entries' -> 'true') }
		gives: 'k1 = 1                             # 111
k2 = false                         # 222
k3 = "public"                      # 333
k4 = ["/home/www", "/var/lib/www"] # 4444444444444444444444
k6 = { a = "yes", table = "yes" }  # 4444444444444444444444
k5 = false                         # 555
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testAlignEntriesNoComments [
	"test_align_entries_no_comments"

	self
		format: '
entry1asdasd =  "string"     # trailing comment
entry2asd   = "longer_string"        # trailing comment
a         = "longer_string_hm" # trailing comment
'
		with: { ('align_comments' -> 'false'). ('align_entries' -> 'true') }
		gives: '
entry1asdasd = "string" # trailing comment
entry2asd    = "longer_string" # trailing comment
a            = "longer_string_hm" # trailing comment
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testArrayCollapse [
	"array_collapse"

	self
		format: '
my_array = [
    [
        [
            [
                "my_value",
            ],
        ],
    ],
]
'
		with: { ('array_auto_collapse' -> 'true'). ('compact_arrays' -> 'true'). ('indent_string' -> '    ') }
		gives: '
my_array = [[[["my_value"]]]]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testArrayMaxNewLines [
	"array_max_new_lines"

	self
		format: '
my_array = [
    [
        [
            [
                "my_value"











            ]
        ]
    ]
]
'
		with: { ('array_auto_collapse' -> 'false'). ('array_trailing_comma' -> 'false'). ('indent_string' -> '    ') }
		gives: '
my_array = [
    [
        [
            [
                "my_value"


            ]
        ]
    ]
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testArrayNoTrailingComma [
	"array_no_trailing_comma"

	self
		format: '
my_array = [
    [
        [
            [
                "my_value",
            ]
        ]
    ]
]
'
		with: { ('array_auto_collapse' -> 'false'). ('array_trailing_comma' -> 'false'). ('indent_string' -> '    ') }
		gives: '
my_array = [
    [
        [
            [
                "my_value"
            ]
        ]
    ]
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCargoToml [
	"test_cargo_toml"

	self
		format: '
[package]
authors = ["tamasfe"]
categories = ["parser-implementations", "parsing"]
description = "A TOML parser, analyzer and formatter library"
edition = "2018"
homepage = "https://taplo.tamasfe.dev"
keywords = ["toml", "parser", "formatter", "linter"]
license = "MIT"
name = "taplo"
readme = "../README.md"
repository = "https://github.com/tamasfe/taplo"
version = "0.5.4"

[lib]
crate-type = ["cdylib", "lib"]

[features]
serde = ["serde_crate", "serde_json"]
schema = ["once_cell", "schemars", "serde"]
rewrite = []

[dependencies]
glob = "0.3"
indexmap = "1.6.2"
logos = "0.12.0"
regex = "1.5.4"
rowan = "0.12.6"
semver = { version = "1.0.3", features = ["serde"] }
smallvec = "1.6.1"

chrono = { version = "0.4", optional = true }
time = { version = "0.2", optional = true }

once_cell = { version = "1.8.0", optional = true }
schemars = { version = "0.8.3", optional = true }
serde_crate = { package = "serde", version = "1", features = ["derive"], optional = true }
serde_json = { version = "1", optional = true }
verify = { version = "0.3", features = ["schemars", "serde"], optional = true }

[target.''cfg(target_arch = "wasm32")''.dependencies]
wasm-bindgen = { version = "0.2", features = ["serde-serialize"] }
toml = "0.7"

[dev-dependencies]
assert-json-diff = "2"
serde_json = "1"
toml = "0.7"
difference = "2.0.0"

[package.metadata.docs.rs]
features = ["serde", "schema", "chrono", "rewrite"]
'
		with: { ('array_auto_collapse' -> 'false'). ('array_auto_expand' -> 'true'). ('column_width' -> '90'). ('indent_string' -> '    ') }
		gives: '
[package]
authors = ["tamasfe"]
categories = ["parser-implementations", "parsing"]
description = "A TOML parser, analyzer and formatter library"
edition = "2018"
homepage = "https://taplo.tamasfe.dev"
keywords = ["toml", "parser", "formatter", "linter"]
license = "MIT"
name = "taplo"
readme = "../README.md"
repository = "https://github.com/tamasfe/taplo"
version = "0.5.4"

[lib]
crate-type = ["cdylib", "lib"]

[features]
serde = ["serde_crate", "serde_json"]
schema = ["once_cell", "schemars", "serde"]
rewrite = []

[dependencies]
glob = "0.3"
indexmap = "1.6.2"
logos = "0.12.0"
regex = "1.5.4"
rowan = "0.12.6"
semver = { version = "1.0.3", features = ["serde"] }
smallvec = "1.6.1"

chrono = { version = "0.4", optional = true }
time = { version = "0.2", optional = true }

once_cell = { version = "1.8.0", optional = true }
schemars = { version = "0.8.3", optional = true }
serde_crate = { package = "serde", version = "1", features = ["derive"], optional = true }
serde_json = { version = "1", optional = true }
verify = { version = "0.3", features = ["schemars", "serde"], optional = true }

[target.''cfg(target_arch = "wasm32")''.dependencies]
wasm-bindgen = { version = "0.2", features = ["serde-serialize"] }
toml = "0.7"

[dev-dependencies]
assert-json-diff = "2"
serde_json = "1"
toml = "0.7"
difference = "2.0.0"

[package.metadata.docs.rs]
features = ["serde", "schema", "chrono", "rewrite"]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentAfterEntry [
	"comment_after_entry"

	self
		format: 'incremental = true

debug = 0 # Set this to 1 or 2 to get more useful backtraces in debugger.
'
		with: {  }
		gives: 'incremental = true

debug = 0 # Set this to 1 or 2 to get more useful backtraces in debugger.
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentAfterEntryAgain [
	"test_comment_after_entry"

	self
		format: '
a = "b" # comment
'
		with: { ('column_width' -> '1') }
		gives: '
a = "b" # comment
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentBeforeEntry [
	"comment_before_entry"

	self
		format: '

# hello
[lib]
# bello
incremental = true
'
		with: {  }
		gives: '

# hello
[lib]
# bello
incremental = true
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentInArray [
	"test_comment_in_array"

	self
		format: '
[features]
myfeature = [
  "feature1",
  # needed because blah blah blah reason that only makes sense when attached to feature2
  "feature2",
] # comment2
nextfeature = []
'
		with: { ('align_entries' -> 'false') }
		gives: '
[features]
myfeature = [
  "feature1",
  # needed because blah blah blah reason that only makes sense when attached to feature2
  "feature2",
] # comment2
nextfeature = []
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentIndentation [
	"comment_indentation"

	self
		format: '# aaasd

[profile]

# asd
   # asd

# bsd 
 # bsd
asd = ""

# csd
    [profile.release]

    incremental  = true 
    lol = 2 #yo
    debug = 0          # Set this to 1 or 2 to get more useful backtraces in debugger.

    # asd'
		with: { ('indent_tables' -> 'true') }
		gives: '# aaasd

[profile]

# asd
# asd

# bsd 
# bsd
asd = ""

  # csd
  [profile.release]

  incremental = true
  lol = 2            #yo
  debug = 0          # Set this to 1 or 2 to get more useful backtraces in debugger.

  # asd
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentWithBrackets [
	"test_comment_with_brackets"

	self
		format: '
my_array = [
  # [x]
  "y",
]
'
		with: {  }
		gives: '
my_array = [
  # [x]
  "y",
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCommentsInArray [
	"test_comments_in_array"

	self
		format: '
[main]
my_array = [
  #Items
  "a",
  "b", # Some comment
  "c", # This is special

  # Other items
  "d",
  "e",
  "f",

  # Some other items we decided not to include
  # "g",
  # "h",
  # "i",

  "item",
]
'
		with: {  }
		gives: '
[main]
my_array = [
  #Items
  "a",
  "b", # Some comment
  "c", # This is special

  # Other items
  "d",
  "e",
  "f",

  # Some other items we decided not to include
  # "g",
  # "h",
  # "i",

  "item",
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testCompactEntries [
	"test_compact_entries"

	self
		format: '
entry1asdasd =  "string"     # trailing comment
entry2asd   = "longer_string"        # trailing comment
a         = "longer_string_hm" # trailing comment
inline_table = { key = "value" }
'
		with: { ('align_comments' -> 'true'). ('align_entries' -> 'false'). ('compact_entries' -> 'true') }
		gives: '
entry1asdasd="string"        # trailing comment
entry2asd="longer_string"    # trailing comment
a="longer_string_hm"         # trailing comment
inline_table={ key="value" }
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testIndentEntries [
	"indent_entries"

	self
		format: '
[table]

  entry = "stuff"

  [table.subtable]
    nested_entry = 2

    [[table.subtable.array]]
      entry_array = [
        "value",
        [
          "nested_value"
        ]
      ]

    [[table.subtable.array]]
      entry_array = [
        "value",
        [
          "nested_value"
        ]
      ]

[not_sub_table]

  another_entry = 3
'
		with: { ('array_auto_collapse' -> 'false'). ('array_trailing_comma' -> 'false'). ('indent_entries' -> 'true'). ('indent_tables' -> 'true'). ('indent_string' -> '  ') }
		gives: '
[table]

  entry = "stuff"

  [table.subtable]
    nested_entry = 2

    [[table.subtable.array]]
      entry_array = [
        "value",
        [
          "nested_value"
        ]
      ]

    [[table.subtable.array]]
      entry_array = [
        "value",
        [
          "nested_value"
        ]
      ]

[not_sub_table]

  another_entry = 3
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testMoreCommentAlignments [
	"test_more_comment_alignments"

	self
		format: '
entry1asdasd = "string"     # trailing comment
entry2asd = "longer_string" # trailing comment
a = "longer_string_hm"      # trailing comment
'
		with: { ('align_comments' -> 'true'). ('align_entries' -> 'false') }
		gives: '
entry1asdasd = "string"     # trailing comment
entry2asd = "longer_string" # trailing comment
a = "longer_string_hm"      # trailing comment
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testMultipleComments [
	"multiple_comments"

	self
		format: '
# comments at the start
# comments at the start
# comments at the start

[table1] # comment after table

# comment before table
[table2] # comment after table
# comment under table

# multiple
# comment
# lines
entry = "value"

entry_2 = true # comment
# comment
# comment

# free-standing comments
# free-standing comments
# free-standing comments

# table comment
# table comment
[table3]
# comment after table
# comment after table
another_entry = 2

# free-standing comments
# free-standing comments
# free-standing comments

array = [ # comment at start
    "value",
    # multiple comments in array
    # multiple comments in array
    # multiple comments in array
    # multiple comments in array

    # multiple comments in array
    # multiple comments in array

    "value",

    # multiple comments in array
    # multiple comments in array
    "value",
] # trailing comment
# trailing comment under

# trailing comments
# trailing comments
# trailing comments
'
		with: { ('indent_string' -> '    ') }
		gives: '
# comments at the start
# comments at the start
# comments at the start

[table1] # comment after table

# comment before table
[table2] # comment after table
# comment under table

# multiple
# comment
# lines
entry = "value"

entry_2 = true # comment
# comment
# comment

# free-standing comments
# free-standing comments
# free-standing comments

# table comment
# table comment
[table3]
# comment after table
# comment after table
another_entry = 2

# free-standing comments
# free-standing comments
# free-standing comments

array = [ # comment at start
    "value",
    # multiple comments in array
    # multiple comments in array
    # multiple comments in array
    # multiple comments in array

    # multiple comments in array
    # multiple comments in array

    "value",

    # multiple comments in array
    # multiple comments in array
    "value",
] # trailing comment
# trailing comment under

# trailing comments
# trailing comments
# trailing comments
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testMultipleCommentsIndented [
	"multiple_comments_indented"

	self
		format: '
#General settings
[general]
    #Is Enabled?
    enabled = true
    #Cost
    #Range: > -2147483648
    cost = 10
    #Is Starter Glyph?
    starter = false
    #The maximum number of times this glyph may appear in a single spell
    #Range: > 1
    per_spell_limit = 2147483647

# table comments
# table comments
# table comments
[another_table]
    # comment under table
    # comment under table
'
		with: { ('indent_entries' -> 'true'). ('indent_string' -> '    ') }
		gives: '
#General settings
[general]
    #Is Enabled?
    enabled = true
    #Cost
    #Range: > -2147483648
    cost = 10
    #Is Starter Glyph?
    starter = false
    #The maximum number of times this glyph may appear in a single spell
    #Range: > 1
    per_spell_limit = 2147483647

# table comments
# table comments
# table comments
[another_table]
    # comment under table
    # comment under table
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testNestedArrays [
	"test_nested_arrays"

	self
		format: '
my_array = [
    [
        "my_value",
    ]
]
'
		with: { ('align_comments' -> 'false'). ('align_entries' -> 'true'). ('array_auto_collapse' -> 'false'). ('indent_string' -> '    ') }
		gives: '
my_array = [
    [
        "my_value",
    ],
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testNoExpandInlineTable [
	"no_expand_inline_table"

	self
		format: '
very_long_inline_table = { array = ["aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa"] }
'
		with: { ('indent_string' -> '  '). ('inline_table_expand' -> 'false') }
		gives: '
very_long_inline_table = { array = ["aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa", "aaaaa"] }
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testNoTrailingNewline [
	"no_trailing_newline"

	self
		format: 'no_new_line = {}
'
		with: { ('array_auto_collapse' -> 'true'). ('compact_arrays' -> 'true'). ('trailing_newline' -> 'false'). ('indent_string' -> '    ') }
		gives: 'no_new_line = {}'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSingleCommentAlignment [
	"test_single_comment_alignment"

	self
		format: '
entry1 = "string"  # trailing comment
entry2 = "longer_string"

my_array = [
  #Items
  "abc",
  "b", # Some comment
  "caa",
 # comment
  # Other stuff
]
'
		with: { ('align_comments' -> 'true'). ('align_single_comments' -> 'true') }
		gives: '
entry1 = "string"        # trailing comment
entry2 = "longer_string"

my_array = [
  #Items
  "abc",
  "b",   # Some comment
  "caa",
  # comment
  # Other stuff
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSingleCommentInArray [
	"single_comment_in_array"

	self
		format: '
runtime-benchmarks = [
    # a comment
]
'
		with: { ('indent_entries' -> 'true'). ('indent_tables' -> 'true'). ('indent_string' -> '    ') }
		gives: '
runtime-benchmarks = [
    # a comment
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSingleCommentNoAlignment [
	"test_single_comment_no_alignment"

	self
		format: '
entry1 = "string"  # trailing comment
entry2 = "longer_string"

my_array = [
  #Items
  "abc",
  "b", # Some comment
  "caa",
 # comment
  # Other stuff
]
'
		with: { ('align_comments' -> 'true'). ('align_single_comments' -> 'false') }
		gives: '
entry1 = "string" # trailing comment
entry2 = "longer_string"

my_array = [
  #Items
  "abc",
  "b", # Some comment
  "caa",
  # comment
  # Other stuff
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSortedGroupingsInArray [
	"test_sorted_groupings_in_array"

	self
		format: '
foo = [
  "b",
  "a",
  "c",

  2021-01-01,
  1979-05-27,

  ["x", "a"],
  { b = 2, a = 1 },

  3,
  1,
  2,
  10, # due to the lexicographic order
  3
]
'
		with: { ('reorder_arrays' -> 'true') }
		refuseToReorderTo: '
foo = [
  "a",
  "b",
  "c",

  1979-05-27,
  2021-01-01,

  ["a", "x"],
  { b = 2, a = 1 },

  1,
  10, # due to the lexicographic order
  2,
  3,
  3,
]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSortedInlineTables [
	"test_sorted_inline_tables"

	self
		format: '
foo = { b = 2, a = 1 }

bar = [
  { a = 1, b = 2, c = 3 },
  { b = 2, a = 1, d = 4, e = 5 },
]
'
		with: { ('reorder_inline_tables' -> 'true') }
		refuseToReorderTo: '
foo = { a = 1, b = 2 }

bar = [{ a = 1, b = 2, c = 3 }, { a = 1, b = 2, d = 4, e = 5 }]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testSpaceInLine [
	"test_space_in_line"

	self
		format: ' 
[foo]
 
foo = "bar"
 
bar = "foo"
 

 

 

[bar]
foo = "bar"
'
		with: { ('align_entries' -> 'true') }
		gives: '
[foo]

foo = "bar"

bar = "foo"


[bar]
foo = "bar"
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTableEntriesNoBlankSpace [
	"table_entries_no_blank_space"

	self
		format: '
[a]
hello = "world"
[b]
foo = ["bar"]
'
		with: { ('indent_string' -> '    ') }
		gives: '
[a]
hello = "world"
[b]
foo = ["bar"]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTableEntriesNoBlankSpaceIndentEntries [
	"table_entries_no_blank_space_indent_entries"

	self
		format: '
[a]
    hello = "world"
[b]
    foo = ["bar"]
'
		with: { ('indent_entries' -> 'true'). ('indent_string' -> '    ') }
		gives: '
[a]
    hello = "world"
[b]
    foo = ["bar"]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTableEntriesNoBlankSpaceIndentEntriesAndTables [
	"table_entries_no_blank_space_indent_entries_and_tables"

	self
		format: '
[a]
    hello = "world"
    [a.b]
        foo = ["bar"]
'
		with: { ('indent_entries' -> 'true'). ('indent_tables' -> 'true'). ('indent_string' -> '    ') }
		gives: '
[a]
    hello = "world"
    [a.b]
        foo = ["bar"]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTableIndents [
	"table_indents"

	self
		format: '
[[table]]
    name = "Root Table 1"
    [table.nestedtable]
        name = "Nested parent"
        [[table.nestedtable.subtable]]
            name = "Subtable 1"
        [[table.nestedtable.subtable]]
            name = "Subtable 2"

[[table]]
    name = "Root Table 2"
'
		with: { ('indent_entries' -> 'true'). ('indent_tables' -> 'true'). ('indent_string' -> '    ') }
		gives: '
[[table]]
    name = "Root Table 1"
    [table.nestedtable]
        name = "Nested parent"
        [[table.nestedtable.subtable]]
            name = "Subtable 1"
        [[table.nestedtable.subtable]]
            name = "Subtable 2"

[[table]]
    name = "Root Table 2"
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTooLongArray [
	"test_too_long_array"

	self
		format: '
array_is_just_right = ["this_line_is_exactly_80_characters_long", "filler_data"]
'
		with: { ('array_auto_collapse' -> 'false'). ('array_auto_expand' -> 'true'). ('indent_string' -> '    ') }
		gives: '
array_is_just_right = ["this_line_is_exactly_80_characters_long", "filler_data"]
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testTrailingNewline [
	"trailing_newline"

	self
		format: 'trailing_new_line = {}'
		with: { ('array_auto_collapse' -> 'true'). ('compact_arrays' -> 'true'). ('indent_string' -> '    ') }
		gives: 'trailing_new_line = {}
'
]

{ #category : 'tests' }
TOMLTaploFormatterTest >> testVeryNestedArrays [
	"test_very_nested_arrays"

	self
		format: '
my_array = [
    [
        [
            [
                "my_value",
            ],
        ],
    ],
    [
        [
            [
                "my_value",
            ],
        ],
    ],
    [
        [
            [
                [{ even = { more = ["nested"] } }],
            ],
        ],
    ],
]
'
		with: { ('array_auto_collapse' -> 'false'). ('indent_string' -> '    ') }
		gives: '
my_array = [
    [
        [
            [
                "my_value",
            ],
        ],
    ],
    [
        [
            [
                "my_value",
            ],
        ],
    ],
    [
        [
            [
                [{ even = { more = ["nested"] } }],
            ],
        ],
    ],
]
'
]

{ #category : 'private' }
TOMLTaploFormatterTest >> wordsIn: aString [
	"Leave out what a layout can change."

	^ aString reject: [ :each | each isSeparator or: [ each = $, ] ]
]
