# Shows the bookmarks of one of the user's tags
class TagWidget < Widget
  validate :tag_belongs_to_page_user

  delegate :name, to: :tag, prefix: true

  private

  def tag_belongs_to_page_user
    errors.add(:tag, "must be one of your tags") unless tag && tag.user_id == page&.user_id
  end
end
