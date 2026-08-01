class WorkspacesController < ApplicationController
  before_action :set_workspace, only: :destroy

  def index
    @workspaces = Workspace.includes(:codex_threads).order(:name)
  end

  def new
    @workspace = Workspace.new
  end

  def create
    @workspace = Workspace.new(workspace_params)
    if @workspace.save
      redirect_to root_path, notice: "Workspace added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    @workspace.destroy!
    redirect_to root_path, notice: "Workspace removed."
  end

  private

  def set_workspace
    @workspace = Workspace.find(params[:id])
  end

  def workspace_params
    params.expect(workspace: %i[name path])
  end
end
