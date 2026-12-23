# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rbconfig"

# Ractor contract (cnccs#32): metanorma compiles documents in non-main
# Ractors, so the public API has to run there.
#
# Every example runs in a child Ruby process: once a process has spawned a
# Ractor, later examples in it can fail on lazy class-level state, so the
# suite process never creates one.
RSpec.describe "Ractor conformance" do
  # Runs the block inside Ractor.new in a fresh process and returns its
  # printed result. Ractor#take became Ractor#value in Ruby 4.0.
  def in_child_ractor(args, body)
    script = +"require \"cnccs\"\n"
    script << "ractor = Ractor.new(#{args.inspect}) { |*a| #{body} }\n"
    script << "print(RUBY_VERSION.start_with?('3.') ? ractor.take : ractor.value)\n"

    out, err, status = Open3.capture3(RbConfig.ruby, "-Ilib", "-e", script)
    raise "#{err}#{out}" unless status.success?

    out
  end

  it "fetches a subgroup (with notes) in a non-main Ractor" do
    result = in_child_ractor(
      "J98",
      "ccs = Cnccs.fetch(subgroupcode: a[0]); " \
      "[ccs.code, ccs.fieldcode, ccs.description, ccs.notes.size].inspect",
    )

    expect(result).to eq('["J98", "J", "锅炉及其辅助设备", 3]')
  end

  it "fetches a field in a non-main Ractor" do
    result = in_child_ractor(
      "J",
      "ccs = Cnccs.fetch(fieldcode: a[0]); " \
      "[ccs.code, ccs.description].inspect",
    )

    expect(result).to eq('["J", "机械"]')
  end
end
