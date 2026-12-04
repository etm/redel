# Please see the LICENSE file for copyright and distribution information
require 'markus'
require 'cgi'

module Redel
  # Additions for classes that inherit from MarkUS.
  #
  # String parameters (div_ "text") are escaped by markus. Markup has to be returned
  # from a block (div_ { html }) or added with text_.
  module Helpers
    # add markup as it is
    def text_(markup) #{{{
      @__markus_buffer << markup.to_s
      nil
    end #}}}

    # everything the block adds is returned instead
    def capture #{{{
      start = @__markus_buffer.length
      yield
      @__markus_buffer.slice!(start..-1).join
    end #}}}

    # markus creates <br></br>, which are two line breaks for browsers
    %w{br hr img input meta link param}.each do |name|
      define_method("#{name}_") do |attrs={}|
        mode, @__markus_mode = @__markus_mode, :xml
        element_! name, attrs
        @__markus_mode = mode
        nil
      end
    end

    # for values inside of attributes
    def h(value); CGI.escapeHTML(value.to_s); end

    def space_; text_ '&#160;'; end

    def javascript_(code) #{{{
      script_(:type => 'text/javascript') { "//<![CDATA[\n#{code}\n//]]>" }
      nil
    end #}}}
  end
end
