class Workspace < ApplicationRecord
  has_many :codex_threads, dependent: :destroy

  validates :name, presence: true, length: { maximum: 80 }
  validates :path, presence: true, uniqueness: true
  validate :path_is_an_existing_absolute_directory

  before_validation :normalize_path

  private

  def normalize_path
    self.path = Pathname(path).cleanpath.to_s if path.present?
  end

  def path_is_an_existing_absolute_directory
    return if path.blank?

    pathname = Pathname(path)
    errors.add(:path, "must be absolute") unless pathname.absolute?
    errors.add(:path, "must be an existing directory") unless pathname.directory?
  end
end
