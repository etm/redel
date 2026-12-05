# Please see the LICENSE file for copyright and distribution information
require 'open3'

module ReDel
  # ImageMagick, without needing a native gem
  module Image
    # [width,height] or nil if it is not an image
    def self::size(blob) #{{{
      out, status = Open3.capture2('identify','-format','%w %h\n','-',:stdin_data => blob,:binmode => true,:err => File::NULL)
      status.success? ? out.lines.first.to_s.split.map(&:to_i) : nil
    end #}}}
    # png, fitting into width x height, never enlarged. Resized in linear light, so that thin lines keep their weight
    def self::shrink(blob,width,height) #{{{
      out, status = Open3.capture2('convert','-','-colorspace','RGB','-resize',"#{width.to_i}x#{height.to_i}>",'-colorspace','sRGB','png:-',:stdin_data => blob,:binmode => true,:err => File::NULL)
      status.success? ? out : nil
    end #}}}
  end
end
