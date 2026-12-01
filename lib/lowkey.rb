# frozen_string_literal: true

require_relative 'queries/value_parser'

module Lowkey
  # Loaded when first used, so reading values, like Antlers' templates do, loads only ValueParser.
  { AdapterLoader: 'adapters/adapter_loader', SinatraAdapter: 'adapters/sinatra_adapter',
    ProxyFactory: 'factories/proxy_factory', SourceFactory: 'factories/source_factory', Adapter: 'interfaces/adapter',
    Proxy: 'interfaces/proxy', ReleasableNode: 'interfaces/releasable_node', ReleasedNodeError: 'interfaces/releasable_node',
    ParentMap: 'maps/parent_map', MaskedSource: 'models/masked_source',
    Source: 'models/source', WriteError: 'models/source', BodyProxy: 'proxies/body_proxy',
    ClassProxy: 'proxies/class_proxy', FileProxy: 'proxies/file_proxy', MethodCallProxy: 'proxies/method_call_proxy',
    MethodProxy: 'proxies/method_proxy', ModuleProxy: 'proxies/module_proxy', ParamProxy: 'proxies/param_proxy',
    ReturnProxy: 'proxies/return_proxy', Query: 'queries/query' }.each { |name, path| autoload(name, File.join(__dir__, path)) }

  NAMESPACE_PATTERN = /\A[A-Z]\w*(::[A-Z]\w*)*\z/

  class << self
    def keys
      @keys ||= {}
    end

    # A namespace returns its file proxies. A file path returns its file proxy, loading the file on first access.
    def [](key)
      return keys[key] if keys.key?(key) || !file_path?(key)

      load(key)
    end

    def load(file_path, cache: true, release_nodes: config.release_nodes)
      load_prism
      root_node, lines = parse(file_path)
      file_proxy = ProxyFactory.file_proxy(root_node:, file_path:, lines:)

      parent_map = ParentMap.new(root_node:)
      visitor = Visitor.new(file_proxy:, parent_map:)
      root_node.accept(visitor)

      AdapterLoader.load(file_proxy:)

      if Lowkey.config.cache && cache
        map_file_path(file_proxy:)
        map_definitions(file_proxy:)
      end

      file_proxy.release_nodes if release_nodes
      file_proxy
    end

    # Parses a file, and parses it again with the methods Prism couldn't parse masked, like an RBX file's templates, as
    # Prism's guesses at where they end can run on through the rest of the file. Returns the file's own lines too.
    # The file is read as UTF-8, as Ruby reads source files, rather than in the locale's encoding, which is US-ASCII on
    # build servers without a UTF-8 locale.
    def parse(file_path)
      source = File.read(file_path, encoding: Encoding::UTF_8)
      result = Prism.parse(source, filepath: file_path)
      unless result.errors.empty?
        masked = MaskedSource.new(source:, error_lines: result.errors.map { it.location.start_line }).to_s
        result = Prism.parse(masked, filepath: file_path)
      end

      [result.value, source.lines]
    end

    # Prism takes a while to load, so it's loaded when a file or value is first parsed rather than with Lowkey.
    def load_prism
      return if @prism_loaded

      require 'prism'
      require_relative 'visitors/visitor' # A Prism::Visitor.
      @prism_loaded = true
    end

    def kept
      @kept ||= Set.new
    end

    # Keeps a file proxy in the cache when it's cleared, for gems that look it up after the app has loaded.
    def keep(file_proxy)
      kept << file_proxy
    end

    # Clears cached file proxies to save memory, such as in a boot file once an app has loaded.
    # Kept file proxies stay along with their namespaces, unless "keep" is false.
    def clear(keep: true)
      kept.clear unless keep

      keys.select! do |_key, value|
        next kept.include?(value) unless value.is_a?(Array)

        value.select! { |file_proxy| kept.include?(file_proxy) }
        !value.empty?
      end
    end

    def config
      config = Struct.new(:cache, :release_nodes)
      @config ||= config.new(true, true)
    end

    def configure
      yield(config)
    end

    private

    def file_path?(key)
      key.is_a?(String) && !key.match?(NAMESPACE_PATTERN) && File.file?(key)
    end

    def map_file_path(file_proxy:)
      keys[file_proxy.file_path] = file_proxy

      # Map absolute paths to project root/relative paths.
      project_path = file_proxy.file_path.delete_prefix(Dir.pwd).delete_prefix('/')
      keys[project_path] = file_proxy if project_path != file_proxy.file_path
    end

    # Constants a file assigns, like "Tag = Data.define", are mapped to it as its classes and modules are.
    def map_definitions(file_proxy:)
      [*file_proxy.definitions.keys, *file_proxy.constants].each do |namespace|
        keys[namespace] ||= []
        keys[namespace] << file_proxy
      end
    end
  end
end
