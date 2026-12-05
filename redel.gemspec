Gem::Specification.new do |s|
  s.name             = "redel"
  s.version          = "3.1.0"
  s.platform         = Gem::Platform::RUBY
  s.license          = "GPL-3.0-or-later"
  s.summary          = "Recursive delimiter parser for markup languages"

  s.description      = "Base for grammars that consist of nested patterns with a start and an end, and for their outputs. Originally the wiki parser of CEWebS."

  s.files            = Dir['{lib/**/*}'] + %w(LICENSE Rakefile redel.gemspec README.md AUTHORS)
  s.require_path     = 'lib'
  s.extra_rdoc_files = ['README.md']
  s.test_files       = Dir['test/tc_*.rb']

  s.required_ruby_version = '>=3.2'

  s.authors          = ['Juergen eTM Mangler']
  s.email            = 'juergen.mangler@gmail.com'
  s.homepage         = 'https://github.com/etm/redel'

  s.add_runtime_dependency 'markus', '~> 4.0'
end
