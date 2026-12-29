" Language servers for yegappan/lsp. A server is registered only if its program is installed.
" YAML files that no file name identifies: the content decides, then the path is added to the settings.
" 'kubernetes' stands for the resources of kubernetesVersion and for well-known custom resources.
let s:cloudformation = 'https://raw.githubusercontent.com/awslabs/goformation/master/schema/cloudformation.schema.json'

function! s:associate_schema() abort
  if &filetype !=# 'yaml'
    return
  endif
  let l:text = "\n" . join(getline(1, 200), "\n")
  if l:text =~# '\nAWSTemplateFormatVersion:' || l:text =~# '\nTransform: *AWS::Serverless'
    let l:schema = s:cloudformation
  elseif l:text =~# '\napiVersion: *\S' && l:text =~# '\nkind: *\S'
    let l:schema = 'kubernetes'
  else
    return
  endif
  for l:server in filter(copy(lsp#buffer#BufLspServersGet(bufnr(''))), 'v:val.name ==# "yaml" && v:val.ready')
    let l:settings = l:server.workspaceConfig.yaml
    let l:files = get(l:settings.schemas, l:schema, [])
    if index(l:files, expand('%:p')) < 0
      let l:settings.schemas[l:schema] = l:files + [expand('%:p')]
      if l:schema ==# s:cloudformation && len(l:settings.customTags) == 1
        let l:settings.customTags += s:cloudformation_tags()
      endif
      call l:server.sendNotification('workspace/didChangeConfiguration', {'settings': l:server.workspaceConfig})
    endif
  endfor
endfunction

" Intrinsic functions of CloudFormation, added at the first template
function! s:cloudformation_tags() abort
  let l:tags = []
  for l:name in ['And', 'Base64', 'Cidr', 'Condition', 'Equals', 'FindInMap', 'GetAtt', 'GetAZs', 'If', 'ImportValue',
        \ 'Join', 'Not', 'Or', 'Ref', 'Select', 'Split', 'Sub', 'Transform']
    let l:tags += ['!' . l:name . ' scalar', '!' . l:name . ' sequence', '!' . l:name . ' mapping']
  endfor
  return l:tags
endfunction

" The catalogue of SchemaStore for JSON is not available here, so only the most frequent files
let s:json = map({
      \ 'https://www.schemastore.org/package.json': ['package.json'],
      \ 'https://www.schemastore.org/tsconfig.json': ['tsconfig*.json'],
      \ 'https://docs.renovatebot.com/renovate-schema.json': ['renovate.json', '.renovaterc'],
      \ }, '{"url": v:key, "fileMatch": v:val}')

" ansible-lint runs in ALE: this client sends the root with a slash at the end, and the Ansible server then reports
" its diagnostics for a path that does not match the file
let s:servers = [
      \ #{name: 'jdtls', filetype: 'java', path: 'jdtls',
      \   args: ['--jvm-arg=-Djava.import.generatesMetadataFilesAtProjectRoot=false', '-data', g:kubenoir_data . '/jdtls/' . sha256(getcwd())[:7]],
      \   rootSearch: ['gradlew', 'mvnw', 'pom.xml', 'build.gradle', '.git/']},
      \ #{name: 'groovy', filetype: 'groovy', path: 'groovy-language-server', args: [], rootSearch: ['.git/']},
      \ #{name: 'basedpyright', filetype: 'python', path: 'basedpyright-langserver', args: ['--stdio'],
      \   rootSearch: ['pyproject.toml', '.git/'],
      \   workspaceConfig: #{basedpyright: #{analysis: #{typeCheckingMode: 'standard'}}}},
      \ #{name: 'ruff', filetype: 'python', path: 'ruff', args: ['server'], rootSearch: ['pyproject.toml', '.git/']},
      \ #{name: 'bash', filetype: ['sh', 'bash'], path: 'bash-language-server', args: ['start'],
      \   workspaceConfig: #{bashIde: #{globPattern: '*@(.sh|.inc|.bash|.command)',
      \   shellcheckArguments: '--external-sources'}}},
      \ #{name: 'terraform', filetype: ['terraform', 'terraform-vars'], path: 'terraform-ls', args: ['serve'],
      \   rootSearch: ['.terraform/', '.git/']},
      \ #{name: 'terragrunt', filetype: 'hcl', path: 'terragrunt-ls', args: [], rootSearch: ['.git/']},
      \ #{name: 'ansible', filetype: 'yaml.ansible', path: 'ansible-language-server', args: ['--stdio'],
      \   languageId: {-> 'ansible'}, rootSearch: ['ansible.cfg', '.ansible-lint', '.git/'],
      \   workspaceConfig: #{ansible: #{python: #{interpreterPath: 'python3'}, ansible: #{path: 'ansible'},
      \   executionEnvironment: #{enabled: v:false}, validation: #{enabled: v:false}}}},
      \ #{name: 'yaml', path: 'yaml-language-server', args: ['--stdio'], languageId: {-> 'yaml'},
      \   filetype: ['yaml', 'yaml.docker-compose', 'yaml.github', 'yaml.gitlab', 'yaml.helm-values'],
      \   workspaceConfig: #{redhat: #{telemetry: #{enabled: v:false}}, yaml: #{format: #{enable: v:true},
      \   schemaStore: #{enable: v:true}, kubernetesVersion: '1.36.1', customTags: ['!reference sequence'],
      \   schemas: {}}}},
      \ #{name: 'helm', filetype: 'helm', path: 'helm_ls', args: ['serve'], rootSearch: ['Chart.yaml']},
      \ #{name: 'docker', filetype: 'dockerfile', path: 'docker-langserver', args: ['--stdio']},
      \ #{name: 'json', filetype: ['json', 'jsonc'], path: 'vscode-json-language-server', args: ['--stdio'],
      \   initializationOptions: #{provideFormatter: v:true},
      \   workspaceConfig: #{json: #{validate: #{enable: v:true}, schemas: values(s:json)}}},
      \ #{name: 'tombi', filetype: 'toml', path: 'tombi', args: ['lsp']},
      \ #{name: 'marksman', filetype: 'markdown', path: 'marksman', args: ['server']},
      \ #{name: 'rumdl', filetype: 'markdown', path: 'rumdl', args: ['server']},
      \ ]

" ALE shows the diagnostics of the servers together with those of its linters
let s:options = #{aleSupport: v:true, snippetSupport: v:true, vsnipSupport: v:true, useBufferCompletion: v:true,
      \ popupBorder: v:true, usePopupInCodeAction: v:true, ignoreMissingServer: v:true, semanticHighlight: v:false}

" ALE has no hints and would show them as errors
function! s:hints_to_info(diagnostics) abort
  return map(a:diagnostics, {_, item -> extend(item, {'severity': min([get(item, 'severity', 3), 3])})})
endfunction

function! s:setup() abort
  call g:LspOptionsSet(s:options)
  call filter(s:servers, 'executable(v:val.path)')
  for l:server in s:servers
    let l:server.processDiagHandler = function('s:hints_to_info')
  endfor
  call g:LspAddServer(s:servers)
endfunction

function! s:keys() abort
  nnoremap <buffer> <silent> gd :LspGotoDefinition<CR>
  nnoremap <buffer> <silent> gD :LspGotoDeclaration<CR>
  nnoremap <buffer> <silent> K :LspHover<CR>
  nnoremap <buffer> <silent> grr :LspShowReferences<CR>
  nnoremap <buffer> <silent> gri :LspGotoImpl<CR>
  nnoremap <buffer> <silent> grt :LspGotoTypeDef<CR>
  nnoremap <buffer> <silent> grn :LspRename<CR>
  nnoremap <buffer> <silent> gra :LspCodeAction<CR>
  nnoremap <buffer> <silent> <leader>cr :LspRename<CR>
  nnoremap <buffer> <silent> <leader>ca :LspCodeAction<CR>
  nnoremap <buffer> <silent> <leader>co :LspOrganizeImports<CR>
  nnoremap <buffer> <silent> <leader>ch :LspInlayHints toggle<CR>
  nnoremap <buffer> <silent> <leader>fs :LspDocumentSymbol<CR>
endfunction

augroup ide_lsp
  autocmd!
  autocmd User LspSetup call s:setup()
  autocmd User LspAttached call s:keys() | call s:associate_schema()
  autocmd User LspServerReadyyaml call s:associate_schema()
  " A new file gets its content after the server has started
  autocmd BufWritePost *.yml,*.yaml call s:associate_schema()
augroup END
unlet s:json
