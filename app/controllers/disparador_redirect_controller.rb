class DisparadorRedirectController < ApplicationController
  def redirect
    redirect_to 'https://disparador.agentesintegrados.com', allow_other_host: true
  end
end
