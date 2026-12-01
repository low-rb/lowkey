# Changelog

All notable changes to this project will be documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Minor features that don't break backwards compatibility are released as patches.

## 0.7.7

### Added

- Note the constants a file assigns, like `Tag = Data.define` or `COUNT = 5` in a class, in `file_proxy.constants`, and map them to the file as its classes are, so `Lowkey['Tag']` finds it
- Note the constants a file uses, like `Tag.new`, in its dependencies by the namespace they're used in, so a loader can find the file that defines each

### Fixed

- Map a file with a syntax error rather than raising `undefined method 'start_with?' for nil`, so Ruby can report the error when the file loads

## 0.7.6

### Fixed

- Find the methods Prism couldn't parse once per method rather than once per error, so a file with long templates loads about 2.5 times faster

## 0.7.5

### Fixed

- Read files as UTF-8, as Ruby reads source files, so a template with a character like `—` parses on a build server without a UTF-8 locale, like Cloudflare Pages

## 0.7.4

### Fixed

- Parse a file again with the methods Prism couldn't parse masked, like an RBX file's templates, so the methods below them are found. Prism guessed where those methods end and could run on into the rest of the file, such as when `</div>` started a regex that ended in a later string. The template's bytes become spaces, so lines, columns and offsets still point at the file

## 0.7.3

### Changed

- Read values like `'notes'`, `30`, `-1.5`, `true` and `:x` without Prism, so parsing one never loads it
- Load Lowkey's proxies, factories and adapters when first used, so requiring it to read values loads only ValueParser

## 0.7.2

### Changed

- Delay loading Prism until a file or value is first parsed

### Fixed

- Calls named like Sinatra routes without a route pattern, like `Net::HTTP.get(uri)`, raised a NoMethodError

## 0.7.0

### Added

- Value parser

## 0.6.0

### Changed

- Namespaces are cached per node during a load, which makes loading files around 25% faster
- Prism nodes are released once a file loads, halving the memory of cached files. Reading a released node raises `Lowkey::ReleasedNodeError`. Disable with `config.release_nodes = false`, or per file with `Lowkey.load(file_path, release_nodes: false)`
- Proxies delegate to their source without Forwardable, which allocated an array on every call
- `MethodProxy#rewrite_signature` only rewrites typed params and the return type, keeping the rest of the source as is
- `ParamProxy#export(typed: false)` uses the source of the default value rather than its evaluated value
- `ReturnProxy` has its own source rather than the method's source
- `MethodProxy#expressions?` is only true for a return type when it has an expression

### Added

- Byte offsets on sources/proxies (`start_offset`, `end_offset`, `start_column`, `line_offset`)
- `MethodProxy#signature_end_line` and `ParamProxy#default`
- `MethodProxy#receiver` and `MethodProxy#receiver?` for methods defined like `def self.method`
- `Lowkey[file_path]` loads the file on first access and returns the cached file proxy after that
- `Lowkey.keep(file_proxy)` keeps a file proxy when `Lowkey.clear` is called. `Lowkey.clear(keep: false)` clears everything
- `MethodCallProxy` for method calls, with `node`, `arguments`, `keywords`, `default`, `rewrite(text)` and `remove`. Details and the source are read from the node on first access
- `ModuleProxy#method_calls` builds method call proxies on first access, and `ModuleProxy#add_method_call` adds a method call node
- `Source#rewrite_lines` to edit lines without changing the amount of lines
- `Lowkey::ValueParser` reads values like `nil`, `'text'`, `3` and `:symbol` from text or Prism nodes without evaluating code

### Fixed

- Rewriting multiline signatures, endless methods, splats, blocks, code before `def` and comments after the signature
- `MethodProxy#[]` with a "." key queries the method's node, which was never set
- `def ClassName.method` and `class << ClassName` methods are class methods, and methods defined on other objects are neither class nor instance methods

## 0.5.0

### Added

- RBS export
- Untyped export
- Support virtual file systems

## 0.4.0

### Added

- Proxy source code rewriting via `wrap()`
- Proxy source code exporting via `export()`

### Added

- Support queries
- Create param and return proxies

## 0.2.0

### Added

- Enable or disable caching of results

## 0.1.0

### Added

- Split out LowType::FileParser into Lowkey
