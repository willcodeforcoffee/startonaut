# A custom page made up of widgets, shown at /pages/:segment
class Page < ApplicationRecord
  belongs_to :user
  has_many :widgets, -> { order(:position, :id) }, dependent: :destroy

  normalizes :name, with: ->(name) { name.strip }
  normalizes :segment, with: ->(segment) { Page.segment_for(segment) }

  before_validation :set_default_segment
  before_save :clear_other_home_pages, if: -> { home? && home_changed? }

  validates :name, presence: true, uniqueness: { scope: :user_id }
  validates :segment, uniqueness: { scope: :user_id }
  validates :segment, presence: { message: "must contain a letter or number (a-z, 0-9)" }, if: -> { name.present? }

  # "Work & Play" => "work_play". Keep in sync with page_segment_controller.js
  def self.segment_for(text)
    text.to_s.downcase.gsub(/[^a-z0-9_\-\s]/, "").strip.gsub(/\s+/, "_")
  end

  # Move a widget to a zero-based index, shifting the others
  def move_widget(widget, index)
    with_lock do
      ordered = widgets.reload.to_a
      ordered.delete(widget)
      ordered.insert(index.clamp(0, ordered.size), widget)
      ordered.each_with_index { |item, position| item.update_columns(position: position) }
    end
    widgets.reset
  end

  private

  def set_default_segment
    self.segment = name if segment.blank?
  end

  # Each user has at most one home page
  def clear_other_home_pages
    user.pages.where(home: true).where.not(id: id).update_all(home: false)
  end
end
