# frozen_string_literal: true

Point = Data.define(:x, :y)

module Lowkey
  class Shapes
    SIDES = 4
    Lowkey::Shapes::CORNERS = 4

    def area = SIDES

    def point = Point.new(x: Geometry::ORIGIN, y: ::Float::INFINITY)
  end
end
