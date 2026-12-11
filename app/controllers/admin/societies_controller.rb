module Admin
  # Create and edit societies. Budget edits are guarded by the Society model so
  # the allocation can never drop below what has already been approved.
  class SocietiesController < BaseController
    before_action :set_society, only: %i[edit update]

    # GET /admin/societies/new
    def new
      @society = Society.new
    end

    # POST /admin/societies
    def create
      @society = Society.new(society_params)

      if @society.save
        redirect_to admin_root_path, notice: "#{@society.name} was created."
      else
        render :new, status: 422
      end
    end

    # GET /admin/societies/:id/edit
    def edit; end

    # PATCH/PUT /admin/societies/:id
    def update
      if @society.update(society_params)
        redirect_to admin_root_path, notice: "#{@society.name} was updated."
      else
        render :edit, status: 422
      end
    end

    private

    def set_society
      # Society#to_param is the slug, so admin URLs also carry the slug.
      @society = Society.find_by!(slug: params[:id])
    end

    def society_params
      params.require(:society).permit(:name, :slug, :description, :budget)
    end
  end
end
