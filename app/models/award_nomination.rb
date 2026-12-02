# A school or individual nominated for a TSOI Summit Awards & Recognition
# category. Evidence is uploaded as photos and PDFs (Active Storage, private to
# the admin), with optional links for videos or anything too large to upload.
class AwardNomination < ApplicationRecord
  SCHOOL_CATEGORIES = [
    "Excellence in Holistic Education",
    "Innovative Teaching and Learning",
    "AI Integration in Education",
    "Student Wellbeing",
    "Inclusive Education",
    "Early Years Education",
    "Experiential and Project-Based Learning",
    "Sports Education",
    "Arts and Cultural Education",
    "STEM Education",
    "Environmental Sustainability",
    "Community Engagement",
    "Teacher Development",
    "School Leadership and Governance",
    "Digital Transformation",
    "Future Skills and Career Readiness",
    "Parent Engagement",
    "Learning Spaces and Infrastructure",
    "Reading and Literacy Development",
    "Student Agency and Voice"
  ].freeze

  INDIVIDUAL_CATEGORIES = [
    "Visionary School Leader",
    "Transformational Principal",
    "Innovative Educator",
    "Early Years Educator",
    "STEM Educator",
    "Inclusive Education Champion",
    "Student Wellbeing Champion",
    "Sports Education Leader",
    "Arts and Cultural Education Champion",
    "Emerging Education Leader"
  ].freeze

  TYPES    = %w[School Individual].freeze
  STATUSES = %w[new reviewing shortlisted confirmed not_selected].freeze
  MAX_LINKS = 10
  MAX_FILES = 10
  MAX_FILE_SIZE = 10.megabytes
  # Checked against the type Active Storage detects from the file's contents, not its name.
  FILE_TYPES = %w[image/jpeg image/png image/webp image/heic image/heif application/pdf].freeze
  # Browsers can show these inline; HEIC and anything else downloads.
  INLINE_IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze

  has_many_attached :evidence_files, dependent: :purge

  validates :nomination_type, inclusion: { in: TYPES }
  validates :category, :nominee_name, :city, :contact_name, :contact_email, :contact_phone, :achievement, presence: true
  validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :status, inclusion: { in: STATUSES }
  validates :nominee_name, :school_name, :designation, :city, :state, :contact_name, :contact_role, length: { maximum: 200 }
  validates :contact_email, length: { maximum: 254 }
  validates :contact_phone, length: { maximum: 30 }
  validates :website, length: { maximum: 500 }
  validates :achievement, length: { maximum: 5000 }
  validates :evidence_notes, length: { maximum: 2000 }
  validates :consent, acceptance: { allow_nil: false, message: "box needs to be ticked" }, on: :create
  validate :category_matches_type
  validate :evidence_links_are_urls
  validate :evidence_files_are_acceptable

  before_validation :normalise_evidence_links

  scope :recent, -> { order(created_at: :desc) }

  # Field names as visitors see them on the form, for error messages.
  FIELD_NAMES = {
    "nomination_type" => "Nomination type", "nominee_name" => "Nominee name", "school_name" => "Nominee's school",
    "achievement" => "Why this nomination", "evidence_links" => "Evidence links", "evidence_files" => "Photographs and documents", "evidence_notes" => "What the links show",
    "contact_name" => "Your name", "contact_email" => "Your email", "contact_phone" => "Your phone",
    "contact_role" => "Your relationship to the nominee", "consent" => "The confirmation"
  }.freeze

  def self.human_attribute_name(attribute, options = {})
    FIELD_NAMES.fetch(attribute.to_s) { super }
  end

  def self.categories_for(type)
    type == "Individual" ? INDIVIDUAL_CATEGORIES : SCHOOL_CATEGORIES
  end

  # "01 Excellence in Holistic Education" … "30 Emerging Education Leader", as on the category sheet.
  def self.numbered(category)
    index = (SCHOOL_CATEGORIES + INDIVIDUAL_CATEGORIES).index(category)
    index ? format("%02d %s", index + 1, category) : category
  end

  # The school website as a link target, only when it is a plain http(s) address.
  def website_url
    website if website.present? && web_url?(website.strip)
  end

  def self.inline_image?(file)
    INLINE_IMAGE_TYPES.include?(file.content_type)
  end

  def evidence_urls
    evidence_links.to_s.split("\n").map(&:strip).reject(&:blank?)
  end

  private

  def category_matches_type
    return if nomination_type.blank? || category.blank?
    errors.add(:category, "isn't one of the #{nomination_type.downcase} categories") unless self.class.categories_for(nomination_type).include?(category)
  end

  # Accepts links separated by new lines, spaces or commas; stores one per line.
  def normalise_evidence_links
    return if evidence_links.nil?
    self.evidence_links = evidence_links.to_s.split(/[\s,]+/).map(&:strip).reject(&:blank?).uniq.join("\n")
  end

  def evidence_links_are_urls
    urls = evidence_urls
    if urls.size > MAX_LINKS
      errors.add(:evidence_links, "can have at most #{MAX_LINKS} links")
    elsif (bad = urls.find { |u| !web_url?(u) })
      errors.add(:evidence_links, "must be full web links starting with https:// (check “#{bad.truncate(60)}”)")
    end
  end

  def evidence_files_are_acceptable
    files = evidence_files.to_a
    if files.empty?
      errors.add(:evidence_files, "need at least one photograph or document") if new_record?
      return
    end
    errors.add(:evidence_files, "can be at most #{MAX_FILES} files") if files.size > MAX_FILES
    files.each do |file|
      name = file.filename.to_s.truncate(60)
      if FILE_TYPES.exclude?(file.content_type)
        errors.add(:evidence_files, "must be photos (JPG, PNG, WebP, HEIC) or PDFs: “#{name}” isn't one")
      elsif file.byte_size > MAX_FILE_SIZE
        errors.add(:evidence_files, "must be #{MAX_FILE_SIZE / 1.megabyte} MB or smaller each: “#{name}” is #{(file.byte_size.to_f / 1.megabyte).round(1)} MB")
      end
    end
  end

  def web_url?(value)
    uri = URI.parse(value)
    uri.is_a?(URI::HTTP) && uri.host.present? && value.length <= 500
  rescue URI::InvalidURIError
    false
  end
end
