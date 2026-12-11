require "rails_helper"

RSpec.describe Claims::Revise do
  let(:society) { create(:society) }
  let(:claimant) { create(:user) }
  let(:officer) { create(:user) }

  before do
    create(:membership, user: claimant, society: society, role: :member)
    create(:membership, user: officer, society: society, role: :officer)
  end

  let(:rejected) do
    create(:claim, :rejected, society: society, claimant: claimant,
                              amount_cents: 45_000, decision_note: "Missing itemised receipt")
  end

  it "creates a new revised claim linked to the rejected one" do
    revised = described_class.call(claim: rejected, actor: claimant,
                                   attributes: { amount: "300.00", receipt_reference: "itemised.pdf" })

    expect(revised).to be_persisted
    expect(revised).to be_revised
    expect(revised.revision_number).to eq(2)
    expect(revised.previous_claim).to eq(rejected)
    expect(revised.society).to eq(society)
    expect(revised.claimant).to eq(claimant)
    expect(revised.amount_cents).to eq(30_000)
    expect(revised.receipt_reference).to eq("itemised.pdf")
  end

  it "keeps the rejected claim untouched for history" do
    described_class.call(claim: rejected, actor: claimant, attributes: { amount: "300.00" })

    rejected.reload
    expect(rejected.status).to eq("rejected")
    expect(rejected.amount_cents).to eq(45_000)
    expect(rejected.decision_note).to eq("Missing itemised receipt")
  end

  it "copies unchanged fields from the rejected claim" do
    revised = described_class.call(claim: rejected, actor: claimant, attributes: {})

    expect(revised.title).to eq(rejected.title)
    expect(revised.category).to eq(rejected.category)
    expect(revised.amount_cents).to eq(rejected.amount_cents)
    expect(revised.spent_on).to eq(rejected.spent_on)
    expect(revised.receipt_reference).to eq(rejected.receipt_reference)
  end

  it "increments the revision number along a chain" do
    first_revision = described_class.call(claim: rejected, actor: claimant, attributes: { amount: "300.00" })
    Claims::Reject.call(claim: first_revision, reviewer: officer, decision_note: "Still not itemised")

    second_revision = described_class.call(claim: first_revision, actor: claimant,
                                           attributes: { amount: "280.00" })

    expect(second_revision.revision_number).to eq(3)
    expect(second_revision.previous_claim).to eq(first_revision)
  end

  it "refuses a non-claimant (BR-6)" do
    expect do
      described_class.call(claim: rejected, actor: create(:user), attributes: {})
    end.to raise_error(Claims::NotAuthorized, /Only the claimant can revise this claim/)
  end

  it "refuses to revise a submitted claim" do
    submitted = create(:claim, society: society, claimant: claimant)

    expect do
      described_class.call(claim: submitted, actor: claimant, attributes: {})
    end.to raise_error(Claims::InvalidTransition, /Only a rejected claim can be revised/)
  end

  it "refuses to revise an approved claim (BR-5)" do
    approved = create(:claim, :approved, society: society, claimant: claimant)

    expect do
      described_class.call(claim: approved, actor: claimant, attributes: {})
    end.to raise_error(Claims::InvalidTransition)
  end

  it "refuses a second revision of the same claim" do
    described_class.call(claim: rejected, actor: claimant, attributes: { amount: "300.00" })

    expect do
      described_class.call(claim: rejected.reload, actor: claimant, attributes: { amount: "100.00" })
    end.to raise_error(Claims::InvalidTransition, /already been revised/)
  end

  it "rolls back when the revision input is invalid" do
    expect do
      described_class.call(claim: rejected, actor: claimant, attributes: { amount: "0" })
    end.to raise_error(ActiveRecord::RecordInvalid)

    expect(Claim.where(previous_claim_id: rejected.id)).to be_empty
  end
end
