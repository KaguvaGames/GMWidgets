# Adds the GMWidgets widget target to the Xcode project GameMaker made.
#
# By itself: the extension's Podfile text loads this file when "pod install" has finished, before GameMaker builds the project.
# By hand:   ruby gmwidgets_xcode.rb <folder with the .xcodeproj>          (needs the gem "xcodeproj": gem install xcodeproj)
#
# Run it as often as you like: it finds its own target again and only refreshes it. It changes nothing else of the app target than
# adding one dependency and the phase that copies the widget program into the app. All settings come from the app's Info.plist,
# where GameMaker wrote the extension's options.

require 'fileutils'
require 'json'

module GMWidgetsXcode
  TARGET = 'GMWidgetsExtension'.freeze
  EMBED = 'Embed Foundation Extensions'.freeze
  MIN_IOS = '16.2'.freeze
  SIZES = {
    'small' => '.systemSmall', 'medium' => '.systemMedium', 'large' => '.systemLarge',
    'lock_rect' => '.accessoryRectangular', 'lock_circle' => '.accessoryCircular', 'lock_inline' => '.accessoryInline'
  }.freeze

  module_function

  def say(text)
    puts "GMWidgets: #{text}"
  end

  def run(folder)
    require 'xcodeproj'
    path = Dir.glob(File.join(folder, '*.xcodeproj')).reject { |p| File.basename(p) == 'Pods.xcodeproj' }.first
    raise "no .xcodeproj in #{folder}" unless path

    project = Xcodeproj::Project.open(path)
    app = project.native_targets.find { |t| t.product_type == 'com.apple.product-type.application' }
    raise "#{path} has no app target" unless app

    info_path = setting(app, 'INFOPLIST_FILE').to_s.sub(/\A\$\((SRCROOT|PROJECT_DIR)\)\//, '')
    info = Xcodeproj::Plist.read_from_path(File.expand_path(info_path, folder))
    app_id = resolve(app, info['CFBundleIdentifier'])
    kinds = (info['GMWidgetsKinds'] || []).select { |k| %w[true 1].include?(k['enabled'].to_s.downcase) && !k['id'].to_s.strip.empty? }
    group = info['GMWidgetsAppGroup'].to_s.gsub('$(PRODUCT_BUNDLE_IDENTIFIER)', app_id)

    files = write_files(folder, info, kinds, group, app_id)
    target = project.native_targets.find { |t| t.name == TARGET } || project.new_target(:app_extension, TARGET, :ios, MIN_IOS, nil, :swift)
    add_sources(project, target, files)
    settings(app, target, info, "#{app_id}.#{blank(info['GMWidgetsBundleSuffix'], 'widgets')}", app_id)
    embed(project, app, target)
    project.save
    say "widget target ready in #{File.basename(path)} (#{kinds.map { |k| k['id'] }.join(', ')}; Live Activity; #{group})"
  end

  def blank(value, other)
    value.to_s.strip.empty? ? other : value.to_s.strip
  end

  def setting(target, key)
    config = target.build_configurations.find { |c| c.name == 'Release' } || target.build_configurations.first
    config.build_settings[key] || (target.project.build_configurations.find { |c| c.name == config.name }&.build_settings || {})[key]
  end

  # "$(PRODUCT_BUNDLE_IDENTIFIER)" and ${...} -> the app target's value
  def resolve(target, value)
    4.times do
      break unless value.to_s =~ /\$[({]([A-Za-z0-9_]+)(:[a-z0-9]+)?[)}]/
      name = Regexp.last_match(1)
      value = value.sub(Regexp.last_match(0), name == 'PRODUCT_NAME' || name == 'TARGET_NAME' ? target.name : setting(target, name).to_s)
    end
    value.to_s
  end

  def swift(text)
    text.to_s.to_json
  end

  # ---- the target's files: <folder>/GMWidgetsExtension -------------------------------------------------------------------

  def write_files(folder, info, kinds, group, app_id)
    out = File.join(folder, TARGET)
    FileUtils.mkdir_p(out)
    Dir.glob(File.join(__dir__, '*.swift')).each { |f| FileUtils.cp(f, out) unless File.expand_path(__dir__) == File.expand_path(out) }
    # the game's own views: included files named gmwidgets_<anything>.swift, moved so that the app doesn't ship them
    Dir.glob(File.join(folder, '**', 'gmwidgets_*.swift')).reject { |f| f.start_with?(out) }.each do |f|
      FileUtils.mv(f, File.join(out, File.basename(f).downcase), force: true)
      say "own view file #{File.basename(f)}"
    end
    own = Dir.glob(File.join(out, 'gmwidgets_*.swift'))
    FileUtils.rm_f(File.join(out, 'GMWidgetsCustom.swift')) if own.any? { |f| File.read(f).include?('func gmwidgetsCustomView') }
    File.write(File.join(out, 'GMWidgetsKinds.swift'), kinds_source(kinds))

    plist = {
      'CFBundleDevelopmentRegion' => 'en', 'CFBundleExecutable' => '$(EXECUTABLE_NAME)', 'CFBundleIdentifier' => '$(PRODUCT_BUNDLE_IDENTIFIER)',
      'CFBundleName' => '$(PRODUCT_NAME)', 'CFBundleDisplayName' => info['CFBundleDisplayName'] || info['CFBundleName'] || 'Widgets',
      'CFBundleInfoDictionaryVersion' => '6.0', 'CFBundlePackageType' => '$(PRODUCT_BUNDLE_PACKAGE_TYPE)',
      # Apple wants the same versions in the app and its widget program
      'CFBundleShortVersionString' => info['CFBundleShortVersionString'] || '1.0', 'CFBundleVersion' => info['CFBundleVersion'] || '1',
      'NSExtension' => { 'NSExtensionPointIdentifier' => 'com.apple.widgetkit-extension' },
      'NSSupportsLiveActivities' => true,
      'GMWidgetsAppGroup' => group,
      'GMWidgetsScheme' => info['GMWidgetsScheme'].to_s.gsub('$(PRODUCT_BUNDLE_IDENTIFIER)', app_id)
    }
    Xcodeproj::Plist.write_to_path(plist, File.join(out, 'Info.plist'))
    Xcodeproj::Plist.write_to_path({ 'com.apple.security.application-groups' => [group] }, File.join(out, "#{TARGET}.entitlements"))
    Dir.glob(File.join(out, '*.swift')).sort
  end

  def kinds_source(kinds)
    text = +"// Made by gmwidgets_xcode.rb from the extension options. Changes here are lost.\n\nimport SwiftUI\nimport WidgetKit\n\n"
    kinds.each_with_index do |k, i|
      sizes = k['sizes'].to_s.split(',').map { |s| SIZES[s.strip] }.compact
      sizes = ['.systemSmall'] if sizes.empty?
      text << "struct GMWidgetsSlot#{i + 1}: Widget {\n    var body: some WidgetConfiguration {\n" \
              "        gmwidgetsConfiguration(kind: #{swift(k['id'].strip)}, title: #{swift(k['title'])}, description: #{swift(k['description'].to_s.gsub("\\'", "'"))},\n" \
              "                               families: [#{sizes.join(', ')}])\n    }\n}\n\n"
    end
    text << "@main\nstruct GMWidgetsBundle: WidgetBundle {\n    var body: some Widget {\n"
    kinds.each_index { |i| text << "        GMWidgetsSlot#{i + 1}()\n" }
    text << "        GMWidgetsLiveActivity()\n    }\n}\n"
  end

  # ---- the project ----------------------------------------------------------------------------------------------------------

  def add_sources(project, target, files)
    group = project.main_group[TARGET] || project.main_group.new_group(TARGET, TARGET)
    target.source_build_phase.clear
    group.clear
    # GameMaker lists every included file in the app: the own view files are no longer there
    project.files.select { |f| File.basename(f.path.to_s).downcase =~ /\Agmwidgets_.*\.swift\z/ && f.parent != group }.each do |f|
      f.build_files.each(&:remove_from_project)
      f.remove_from_project
    end
    files.each { |f| target.source_build_phase.add_file_reference(group.new_reference(File.basename(f))) }
    group.new_reference('Info.plist')
    group.new_reference("#{TARGET}.entitlements")
  end

  def settings(app, target, info, widget_id, app_id)
    target.build_configurations.each do |config|
      mine = config.build_settings
      from = (app.build_configurations.find { |c| c.name == config.name } || app.build_configurations.first).build_settings
      mine.clear
      mine.merge!(
        'PRODUCT_NAME' => '$(TARGET_NAME)', 'PRODUCT_BUNDLE_IDENTIFIER' => widget_id, 'INFOPLIST_FILE' => "#{TARGET}/Info.plist", 'GENERATE_INFOPLIST_FILE' => 'NO',
        'CODE_SIGN_ENTITLEMENTS' => "#{TARGET}/#{TARGET}.entitlements", 'CODE_SIGN_STYLE' => from['CODE_SIGN_STYLE'] || 'Automatic', 'PROVISIONING_PROFILE_SPECIFIER' => '',
        'PROVISIONING_PROFILE' => '', 'SDKROOT' => 'iphoneos', 'SWIFT_VERSION' => '5.0', 'IPHONEOS_DEPLOYMENT_TARGET' => MIN_IOS,
        'TARGETED_DEVICE_FAMILY' => from['TARGETED_DEVICE_FAMILY'] || '1,2',
        'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'],
        'SKIP_INSTALL' => 'YES', 'APPLICATION_EXTENSION_API_ONLY' => 'YES', 'SWIFT_EMIT_LOC_STRINGS' => 'NO', 'ENABLE_BITCODE' => 'NO',
        # the app's own settings for its C++ code don't belong here
        'OTHER_LDFLAGS' => '', 'SWIFT_OBJC_INTEROP_MODE' => 'objc', 'GCC_PREFIX_HEADER' => '', 'GCC_PRECOMPILE_PREFIX_HEADER' => 'NO', 'SWIFT_OBJC_BRIDGING_HEADER' => '',
        'SWIFT_OPTIMIZATION_LEVEL' => config.name =~ /debug/i ? '-Onone' : '-O', 'DEBUG_INFORMATION_FORMAT' => config.name =~ /debug/i ? 'dwarf' : 'dwarf-with-dsym'
      )
      %w[DEVELOPMENT_TEAM MARKETING_VERSION CURRENT_PROJECT_VERSION VERSIONING_SYSTEM CODE_SIGN_IDENTITY CODE_SIGN_IDENTITY[sdk=iphoneos*]].each do |key|
        value = from[key] || (app.project.build_configurations.find { |c| c.name == config.name }&.build_settings || {})[key]
        mine[key] = value unless value.nil?
      end
    end
  end

  def embed(project, app, target)
    app.add_dependency(target) unless app.dependencies.any? { |d| d.target&.name == TARGET }
    phase = app.copy_files_build_phases.find { |p| p.name == EMBED } || app.new_copy_files_build_phase(EMBED)
    phase.symbol_dst_subfolder_spec = :plug_ins
    phase.dst_path = ''
    return if phase.files_references.include?(target.product_reference)

    phase.add_file_reference(target.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  end
end

GMWidgetsXcode.run(File.expand_path(ARGV[0] || Dir.pwd)) if $PROGRAM_NAME == __FILE__
