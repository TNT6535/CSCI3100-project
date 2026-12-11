require "rails_helper"

RSpec.describe Claim do
  let(:society) { create(:society) }
  let(:claimant) { create(:user) }
  let(:officer) { create(:user) }

  before do
    create(:membership, user: claimant, society: society, role: :member)
    create(:membership, user: officer, society: society, role: :officer)
  end

  def build_claim(**attributes)
    build(:claim, society: society, claimant: claimant, **attributes)
  end

  describe "validations" do
    it "is valid with valid attributes" do
      expect(build_claim).to be_valid
    end

    it "requires a title of at least 3 characters" do
      expect(build_claim(title: "ab")).not_to be_valid
      expect(build_claim(title: "")).not_to be_valid
    end

    it "requires a positive amount within the per-claim limit" do
      expect(build_claim(amount_cents: 0)).not_to be_valid
      expect(build_claim(amount_cents: -100)).not_to be_valid
      expect(build_claim(amount_cents: described_class::MAX_AMOUNT_CENTS + 1)).not_to be_valid
      expect(build_claim(amount_cents: described_class::MAX_AMOUNT_CENTS)).to be_valid
    end

    it "requires a receipt reference" do
      claim = build_claim(receipt_reference: nil)

      expect(claim).not_to be_valid
      expect(claim.errors[:receipt_reference]).to include("can't be blank")
    end

    it "requires a spent_on date that is not in the future" do
      claim = build_claim(spent_on: Date.current + 1)

      expect(claim).not_to be_valid
      expect(claim.errors[:spent_on]).to include("can't be in the future")
    end

    it "requires a known category" do
      expect(build_claim(category: :gambling)).not_to be_valid
    end

    it "requires the claimant to belong to the society" do
      outsider = create(:user)
      # Built without the factory's membership callback on purpose.
      claim = Claim.new(
        society: society,
        claimant: outsider,
        title: "Outsider claim",
        category: :supplies,
        amount_cents: 1_000,
        spent_on: Date.current,
        receipt_reference: "receipt.pdf"
      )

      expect(claim).not_to be_valid
      expect(claim.errors[:claimant]).to include("must be a member of the society")
    end

    it "requires a decision note when rejected" do
      claim = build_claim(status: :rejected, reviewer: officer, reviewed_at: Time.current,
                          decision_note: "")

      expect(claim).not_to be_valid
      expect(claim.errors[:base]).to include("A rejection needs a decision note")
    end

    it "does not allow the society to change after creation" do
      claim = create(:claim, society: society, claimant: claimant)
      other = create(:society)

      claim.society = other

      expect(claim).not_to be_valid
      expect(claim.errors[:society_id]).to include("cannot be changed")
    end

    it "does not allow the claimant to change after creation" do
      claim = create(:claim, society: society, claimant: claimant)
      other = create(:user)
      create(:membership, user: other, society: society, role: :member)

      claim.claimant = other

      expect(claim).not_to be_valid
      expect(claim.errors[:claimant_id]).to include("cannot be changed")
    end

    it "does not allow an approved claim to be changed (BR-5)" do
      claim = create(:claim, :approved, society: society, claimant: claimant)

      claim.amount_cents = 1_000

      expect(claim).not_to be_valid
      expect(claim.errors[:base]).to include("Approved claims cannot be edited.")
    end

    it "allows at most one revision of a claim" do
      rejected = create(:claim, :rejected, society: society, claimant: claimant)
      create(:claim, society: society, claimant: claimant, status: :revised,
                     previous_claim: rejected, revision_number: 2)
      second = build(:claim, society: society, claimant: claimant, status: :revised,
                             previous_claim: rejected, revision_number: 2)

      expect(second).not_to be_valid
      expect(second.errors[:previous_claim_id]).to include("has already been taken")
    end
  end

  describe "the amount virtual attribute" do
    it "parses a dollar string into cents" do
      claim = build_claim
      claim.amount = "1,234.50"

      expect(claim.amount_cents).to eq(123_450)
    end

    it "returns nil cents for an unparseable string" do
      claim = build_claim
      claim.amount = "twelve"

      expect(claim.amount_cents).to be_nil
      expect(claim).not_to be_valid
      expect(claim.errors[:amount_cents]).to include("is not a number")
    end

    it "formats existing cents for the form" do
      expect(build_claim(amount_cents: 25_000).amount).to eq("250.00")
      expect(build_claim(amount_cents: nil).amount).to be_nil
    end

    it "uses 'Amount' in validation messages" do
      claim = build_claim(amount_cents: 0)

      expect(claim).not_to be_valid
      expect(claim.errors.full_messages).to include("Amount must be greater than 0")
    end
  end

  describe "#editable_by?" do
    it "allows the claimant to edit a submitted claim" do
      claim = create(:claim, society: society, claimant: claimant)

      expect(claim.editable_by?(claimant)).to be(true)
    end

    it "forbids anyone else" do
      claim = create(:claim, society: society, claimant: claimant)

      expect(claim.editable_by?(officer)).to be(false)
    end

    it "forbids editing an approved claim, even by its claimant" do
      claim = create(:claim, :approved, society: society, claimant: claimant)

      expect(claim.editable_by?(claimant)).to be(false)
    end
  end

  describe "#revisable_by?" do
    it "allows the claimant to revise a rejected claim once" do
      claim = create(:claim, :rejected, society: society, claimant: claimant)

      expect(claim.revisable_by?(claimant)).to be(true)
    end

    it "forbids revising a claim that already has a revision" do
      rejected = create(:claim, :rejected, society: society, claimant: claimant)
      create(:claim, society: society, claimant: claimant, status: :revised,
                     previous_claim: rejected, revision_number: 2)

      expect(rejected.reload.revisable_by?(claimant)).to be(false)
    end

    it "forbids revising a submitted or approved claim" do
      expect(create(:claim, society: society, claimant: claimant).revisable_by?(claimant)).to be(false)
      expect(create(:claim, :approved, society: society, claimant: claimant).revisable_by?(claimant)).to be(false)
    end
  end

  describe "#reviewable_by?" do
    it "allows an officer of the society to review a pending claim" do
      claim = create(:claim, society: society, claimant: claimant)

      expect(claim.reviewable_by?(officer)).to be(true)
    end

    it "forbids self review even for an officer" do
      claim = create(:claim, society: society, claimant: officer)

      expect(claim.reviewable_by?(officer)).to be(false)
    end

    it "forbids members and non-members" do
      claim = create(:claim, society: society, claimant: claimant)

      expect(claim.reviewable_by?(create(:user))).to be(false)
      expect(claim.reviewable_by?(nil)).to be(false)
    end

    it "forbids reviewing an already decided claim" do
      approved = create(:claim, :approved, society: society, claimant: claimant)
      rejected = create(:claim, :rejected, society: society, claimant: claimant)

      expect(approved.reviewable_by?(officer)).to be(false)
      expect(rejected.reviewable_by?(officer)).to be(false)
    end
  end

  describe "status helpers" do
    it "treats submitted and revised as awaiting review" do
      expect(build_claim(status: :submitted)).to be_awaiting_review
      expect(build_claim(status: :revised)).to be_awaiting_review
      expect(build_claim(status: :approved)).not_to be_awaiting_review
      expect(build_claim(status: :rejected)).not_to be_awaiting_review
    end

    it "knows whether it is a revision" do
      rejected = create(:claim, :rejected, society: society, claimant: claimant)
      revision = create(:claim, society: society, claimant: claimant, status: :revised,
                                previous_claim: rejected, revision_number: 2)

      expect(revision).to be_revision
      expect(build_claim).not_to be_revision
    end
  end

  describe ".filtered" do
    let(:alice) { create(:user, name: "Alice Chan") }
    let(:ben) { create(:user, name: "Ben Wong") }

    before do
      create(:membership, user: alice, society: society, role: :member)
      create(:membership, user: ben, society: society, role: :member)
    end

    let!(:mtr) do
      create(:claim, society: society, claimant: alice, title: "MTR fare",
                     category: :transportation, amount_cents: 25_000,
                     spent_on: Date.current - 5)
    end
    let!(:lunch) do
      create(:claim, society: society, claimant: alice, title: "Team lunch",
                     category: :meals, amount_cents: 8_000,
                     spent_on: Date.current - 3)
    end
    let!(:printer) do
      create(:claim, society: society, claimant: ben, title: "Printer ink",
                     category: :supplies, amount_cents: 30_000,
                     spent_on: Date.current - 1)
    end

    it "returns everything when there are no filters" do
      expect(described_class.filtered({})).to contain_exactly(mtr, lunch, printer)
      expect(described_class.filtered(nil)).to contain_exactly(mtr, lunch, printer)
    end

    it "searches the title and description" do
      expect(described_class.filtered(q: "printer")).to contain_exactly(printer)
      expect(described_class.filtered(q: "fictional expense")).to contain_exactly(mtr, lunch, printer)
      expect(described_class.filtered(q: "no match")).to be_empty
    end

    it "filters by status and category" do
      expect(described_class.filtered(status: "submitted")).to contain_exactly(mtr, lunch, printer)
      expect(described_class.filtered(category: "meals")).to contain_exactly(lunch)
    end

    it "ignores unknown status and category values" do
      expect(described_class.filtered(status: "deleted")).to contain_exactly(mtr, lunch, printer)
      expect(described_class.filtered(category: "gambling")).to contain_exactly(mtr, lunch, printer)
    end

    it "filters by claimant name" do
      expect(described_class.filtered(claimant: "Alice")).to contain_exactly(mtr, lunch)
    end

    it "filters by amount range" do
      expect(described_class.filtered(min_amount: "200.00", max_amount: "300.00"))
        .to contain_exactly(mtr, printer)
      expect(described_class.filtered(min_amount: "900.00")).to be_empty
    end

    it "filters by spent_on date range" do
      expect(described_class.filtered(from: (Date.current - 4).to_s))
        .to contain_exactly(lunch, printer)
      expect(described_class.filtered(to: (Date.current - 4).to_s))
        .to contain_exactly(mtr)
    end

    it "ignores invalid dates and amounts" do
      expect(described_class.filtered(from: "not-a-date", min_amount: "abc"))
        .to contain_exactly(mtr, lunch, printer)
    end

    it "escapes SQL LIKE wildcards in the search term" do
      expect(described_class.filtered(q: "%")).to be_empty
    end
  end
end
