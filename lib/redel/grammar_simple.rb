require 'open-uri'
require_relative 'parser'
require_relative 'xhtml'

module ReDel
  class Simple < Grammar
    # end of a link, its text can contain [brackets]
    LINKEND = /\A(?>[^\[\]\n]+|\[[^\[\]\n]*\])*\K\]|\]/

    #### Patterns ####
    #### Name of pattern has to be the first parameter to pattern ####
    #### According to the names the methods are selected ####

    P_SECTION1    = Pattern.new("P_SECTION1",    /\=\=\*?[\t ].*?(\z|\n([\t ]*\n)*)|\A/,     /^(?=\=\=\*?[ \t])|^(?=\/\*\*)|^(?=----)|\z/, true)
    P_SEPARATOR   = Pattern.new("P_SEPARATOR",   /----[^\n]*/,                               /\n|\z/, true)
    P_SECTION2    = Pattern.new("P_SECTION2",    /\=\=\=\*?[\t ].*?(\z|\n([\t ]*\n)*)|\A/,   /^(?=\=\=\=\*?[ \t])|\z/i, true)
    P_SECTION3    = Pattern.new("P_SECTION3",    /\=\=\=\=\*?[\t ].*?(\z|\n([\t ]*\n)*)|\A/, /^(?=\=\=\=\=\*?[ \t])|\z/i, true)
    P_EIMG        = Pattern.new("P_EIMG",        /\[image:/,                                 /\]/)
    P_BLOCKQUOTE  = Pattern.new("P_BLOCKQUOTE",  /(>>|&gt;&gt;)[\t ]+/,                      /\n|\z/, true)
    P_FORMULA1    = Pattern.new("P_FORMULA1",    /\$/,                                       /\$/)
    P_FORMULA2    = Pattern.new("P_FORMULA2",    /^\\\[/,                                    /\\\](.*?)(\n|\z)/)
    P_CODE        = Pattern.new("P_CODE",        / /,                                        /\n(?! )|\z/,true)
    P_CHARS       = Pattern.new("P_CHARS",       /___|\.\.\.|---|--|<->|<=>|<-'|->|<-|=>|<=|&lt;-&gt;|&lt;=&gt;|&lt;-'|&lt;-&apos;|-&gt;|&lt;-|=&gt;|&lt;=/, //)
    P_P           = Pattern.new("P_P",           //,                                         /\n|\z/, true)
    P_COMMENT     = Pattern.new("P_COMMENT",     /!!/,                                       /!!/)
    P_UNDERLINE   = Pattern.new("P_UNDERLINE",   /___/,                                      /___/)
    P_STRIKEOUT   = Pattern.new("P_STRIKEOUT",   /---/,                                      /---/)
    P_GLE         = Pattern.new("P_GLE",         /gle[ \t]*\{/,                              /^\}[ \t]*(\n|\z)/, true)
    P_EM          = Pattern.new("P_EM",          /''/,                                       /''/)
    P_LINK        = Pattern.new("P_LINK",        /\[\[/,                                     /\]\]/)
    P_LINK_CEWEBS = Pattern.new("P_LINK_CEWEBS", /\[CEWebS:\/\/|\[cewebs:\/\//,              LINKEND)
    P_LINK_MAIL   = Pattern.new("P_LINK_MAIL",   /\[mailto:/,                                LINKEND)
    P_LINK_WEB    = Pattern.new("P_LINK_WEB",    /\[(http|https|ftp):\/\//,                  LINKEND)
    P_STRONG      = Pattern.new("P_STRONG",      /'''/,                                      /'''/)
    P_RAWHIDE     = Pattern.new("P_RAWHIDE",     /\/\*\*/,                                   /\*\*\/|\z/)
    P_RAW         = Pattern.new("P_RAW",         /\/\*/,                                     /\*\//)
    P_RAWHIDELINE = Pattern.new("P_RAWHIDELINE", /\/\//,                                     /\n|\z/,true)
    P_RAWHIDEBLOCK= Pattern.new("P_RAWHIDEBLOCK",/\/\*\*/,                                   /\*\*\/|\z/,true)
    P_TT          = Pattern.new("P_TT",          /%%/,                                       /%%/)
    P_UL1         = Pattern.new("P_UL1",         /(?=\*[\t ]+)/,                             /\n[\t ]*\n(?=[^*])|\z|\n~ |\n(?=\#[ \t]+)|\n(?=;)|\n(?= )|\n(?=\\\[)|\n(?=>>)|\n(?=\|)/, true)
    P_LU1         = Pattern.new("P_LU1",         /\*[\t ]+/,                                 /\n(?=\*[\t ])|\z/, true)
    P_UL2         = Pattern.new("P_UL2",         /(?=\*\*[\t ]+)/,                           /\*\*\n|\n~ |\z/, true)
    P_LU2         = Pattern.new("P_LU2",         /\*\*[\t ]+/,                               /\n(?=\*\*[\t ])|\z/, true)
    P_UL3         = Pattern.new("P_UL3",         /(?=\*\*\*[\t ]+)/,                         /\*\*\*\n|\n~ |\z/, true)
    P_LU3         = Pattern.new("P_LU3",         /\*\*\*[\t ]+/,                             /\n(?=\*\*\*[\t ])|\z/, true)
    P_COUNTER     = Pattern.new("P_COUNTER",     /#[ \t]*counter:[\t ]*\d+/,                 /(.*?)(\n|\z)/, true)
    P_REVERSE     = Pattern.new("P_REVERSE",     /#[ \t]*counter:[\t ]*(reverse|normal)/,    /(.*?)(\n|\z)/, true)
    P_OL1         = Pattern.new("P_OL1",         /(?=\#[\t ]+)/,                             /\n[\t ]*\n(?=[^#])|\z|\n~ |\n(?=\*[ \t]+)|\n(?=;)|\n(?= )|\n(?=\\\[)|\n(?=>>)|\n(?=\|)/, true)
    P_LO1         = Pattern.new("P_LO1",         /\#[\t ]+/,                                 /\n(?=\#[\t ])|\z/, true)
    P_OL2         = Pattern.new("P_OL2",         /(?=\#\#[\t ]+)/,                           /\#\#\n|\z/, true)
    P_LO2         = Pattern.new("P_LO2",         /\#\#[\t ]+/,                               /\n(?=\#\#[\t ])|\z/, true)
    P_OL3         = Pattern.new("P_OL3",         /(?=\#\#\#[\t ]+)/,                         /\#\#\#\n|\z/, true)
    P_LO3         = Pattern.new("P_LO3",         /\#\#\#[\t ]+/,                             /\n(?=\#\#\#[\t ])|\z/, true)
    P_DL          = Pattern.new("P_DL",          /(?=;[ \t]*[^:]+:)/,                        /\n[\t ]*\n|\z|\n(?= )/, true)
    P_LD          = Pattern.new("P_LD",          /;[ \t]*[^:]+:/,                            /\z|\n(?=;)/, true)

    #### Grammar ####
    #### ROOT must exist and holds the main first level patterns ####
    #### G + patternname is selected to look nested patterns ####
    #### If G + patternname not exists, [] is assumend ####

    ROOT           = [ P_RAWHIDEBLOCK, P_SEPARATOR, P_SECTION1 ]
    GP_SECTION1    = [ P_SECTION2 ]
    GP_SECTION2    = [ P_SECTION3 ]
    GP_SECTION3    = [ P_RAWHIDEBLOCK, P_RAWHIDELINE, P_FORMULA2, P_GLE, P_BLOCKQUOTE, P_UL1, P_COUNTER, P_REVERSE, P_OL1, P_DL, P_CODE, P_P ]
    GP_UL1         = [ P_LU1 ]
    GP_UL2         = [ P_LU2 ]
    GP_UL3         = [ P_LU3 ]
    GP_OL1         = [ P_LO1 ]
    GP_OL2         = [ P_LO2 ]
    GP_OL3         = [ P_LO3 ]
    GP_DL          = [ P_LD ]
    GP_LD          = [ P_RAWHIDE, P_RAW, P_UL1, P_OL1, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LU1         = [ P_RAWHIDE, P_RAW, P_UL2, P_OL2, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LU2         = [ P_RAWHIDE, P_RAW, P_UL3, P_OL3, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LU3         = [ P_RAWHIDE, P_RAW,               P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LO1         = [ P_RAWHIDE, P_RAW, P_UL2, P_OL2, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LO2         = [ P_RAWHIDE, P_RAW, P_UL3, P_OL3, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_LO3         = [ P_RAWHIDE, P_RAW,               P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_TD          = [ P_RAWHIDE, P_RAW, P_UL1, P_OL1, P_P, P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_P           = [ P_RAWHIDE, P_RAW,                    P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_BLOCKQUOTE  = [ P_RAWHIDE, P_RAW, P_UL1, P_UL1,      P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_STRONG      = [ P_RAWHIDE, P_RAW,                              P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_UNDERLINE   = [ P_RAWHIDE, P_RAW,                    P_STRONG, P_TT,              P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_STRIKEOUT   = [ P_RAWHIDE, P_RAW,                    P_STRONG, P_TT, P_UNDERLINE,              P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_EM          = [ P_RAWHIDE, P_RAW,                    P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT,       P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_COMMENT     = [ P_RAWHIDE, P_RAW,                    P_STRONG, P_TT, P_UNDERLINE, P_STRIKEOUT, P_EM,            P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]
    GP_TT          = [ P_RAWHIDE, P_RAW,                    P_STRONG,       P_UNDERLINE, P_STRIKEOUT, P_EM, P_COMMENT, P_CHARS, P_FORMULA1, P_FORMULA2, P_LINK_WEB, P_LINK_MAIL, P_EIMG, P_LINK_CEWEBS ]

    ### Optional functions called when a pattern occurs (m + patternname) ####

    def mP_EIMG(ts,ti,te)
      comp = ti.split(/\|/,3)
      @tree.last.data = ["","",[]]
      case comp.length
        when 1
          @tree.last.data[0] = comp[0]
        when 2
          @tree.last.data[0] = comp[0]
          @tree.last.data[1] = comp[1]
        when 3
          @tree.last.data[0] = comp[0]
          @tree.last.data[1] = comp[2]
          @tree.last.data[2] = comp[1]
        else
          raise TagError
      end
      ""
    end
    def mP_LINK(ts,ti,te)
      comp = ti.split(/\|/,2)
      t = comp[0].to_s.split(/#/,2)
      @tree.last.data = Array.new
      raise TagError if t[0].nil?
      @tree.last.data[0] = t[0]
      @tree.last.data[1] = (t.length > 1 ? t[1] : "")
      comp.length > 1 ? comp[1] : t[0]
    end
    def LINK(ts,ti,te)
      comp = ti.split(/\|/,2)
      @tree.last.data = comp[0]
      comp.length > 1 ? comp[1] : comp[0]
    end
    def mP_LINK_MAIL(ts,ti,te)
      LINK(ts,ti,te)
    end
    def mP_COUNTER(ts,ti,te)
      ts =~ /(\d+)/
      @tree.last.data = $1
      ""
    end
    def mP_REVERSE(ts,ti,te)
      @tree.last.data = (ts =~ /reverse/)
      ""
    end
    def mP_LINK_WEB(ts,ti,te)
      LINK(ts,ts[1..-1] + ti,te)
    end
    def mP_LINK_CEWEBS(ts,ti,te)
      inner = ts[1..-1] + ti
      inner.gsub!(/cewebs:\/\//,'CEWebS://')
      raise TagError unless inner =~ /\|/
      LINK(ts,inner,te)
    end
    def mP_UL1(ts,ti,te)
      ti.chomp("\n")
    end
    def mP_OL1(ts,ti,te)
      mP_UL1(ts,ti,te)
    end
    def mP_SEPARATOR(ts,ti,te) ""; end
    def mP_SECTION1(ts,ti,te)
      h = ts[3..-1]
      if h.class == String
        @tree.last.data = Array.new
        @tree.last.data[0] = ts[2] == '*'
        @tree.last.data[1] = h.strip
      else
        @tree.last.data = nil
      end
      ti
    end
    def mP_SECTION2(ts,ti,te)
      h = ts[4..-1]
      if h.class == String
        @tree.last.data = Array.new
        @tree.last.data[0] = ts[3] == '*'
        @tree.last.data[1] = h.strip
      else
        @tree.last.data = nil
      end
      ti
    end
    def mP_SECTION3(ts,ti,te)
      h = ts[5..-1]
      if h.class == String
        @tree.last.data = Array.new
        @tree.last.data[0] = ts[4] == '*'
        @tree.last.data[1] = h.strip
      else
        @tree.last.data = nil
      end
      ti
    end
    def mP_LD(ts,ti,te)
      h = ts[1..-2]
      @tree.last.data = h.strip
      ti.strip
    end
    def mP_P(ts,ti,te)
      @tree.last.data = 1
      if ts + ti + te == ""
        raise TagSkipError
      end
      if ti.empty? && @tree.length > 1 && @tree[-2].class == CloseTag && @tree[-2].type == "P_P"
        @tree[@tree[-2].open].data += 1
        raise TagSkipError
      end
      ti
    end
    def mP_CODE(ts,ti,te)
      temp = ti.gsub(/^ /,'')
      temp.gsub!(/^\[((http|https|ftp):\/\/[^\]]+)\]/) do |m|
        XHTML::web(URI.parse($1).open.read) rescue ""
      end
      @tree.last.data = temp
      ""
    end
    def mP_BLOCKQUOTE(ts,ti,te)
      ti.gsub(/^(>>|&gt;&gt;)[\t ]*/,'')
    end

    def mP_FORMULA1(ts,ti,te)
      @tree.last.data = ts+ti+te
      ""
    end
    def mP_FORMULA2(ts,ti,te)
      @tree.last.data = '\['+ti+te
      ""
    end

    def mP_CHARS(ts,ti,te)
      @tree.last.data = ts
      "";
    end

    def mP_GLE(ts,ti,te)
      @tree.last.data = XHTML::unweb(ti)
      ""
    end
  end
end
