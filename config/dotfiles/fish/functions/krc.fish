function krc --wraps='kubectl resource-capacity' --description 'alias krc=kubectl resource-capacity'
  kubectl resource-capacity $argv
        
end
