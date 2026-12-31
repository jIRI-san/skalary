@{
    # Copilot hosts share Model. Ordinary CLI and new App kickoffs use the alias effort and context by default.
    # Native tasks take effort from the selected role's ReasoningEffort in Roles and keep caller-owned
    # context. VS Code and Waza use model IDs only.
    # For native replacement calls using secondary-model-mid, use that alias's ReasoningEffort
    # instead of the primary role's effort. Keep the caller's context and existing replacement gates.

    ManifestVersion = 3

    Aliases = @{
        'primary-model-low' = @{
            Model           = 'gpt-6-luna'
            ReasoningEffort = 'xhigh'
            Context         = 'default'
        }
        'primary-model-mid' = @{
            Model           = 'gpt-6.2-sol'
            ReasoningEffort = 'xhigh'
            Context         = 'default'
        }
        'primary-model-high' = @{
            Model           = 'gpt-6.3-astra'
            ReasoningEffort = 'high'
            Context         = 'default'
        }
        'secondary-model-low' = @{
            Model           = 'gpt-6-luna'
            ReasoningEffort = 'xhigh'
            Context         = 'default'
        }
        'secondary-model-mid' = @{
            Model           = 'mai-code-2'
            ReasoningEffort = 'xhigh'
            Context         = 'default'
        }
        'secondary-model-high' = @{
            Model           = 'gpt-6.2-sol'
            ReasoningEffort = 'xhigh'
            Context         = 'default'
        }
    }

    # Isolated launch modes use their separate model pin with high effort and default context.
    RetainedCliModel = 'gpt-6.2-sol'

    AppKickoffRoles = @{
        Implementor = 'primary-model-mid'
        Coordinator = 'primary-model-high'
        Finalizer   = 'primary-model-high'
    }
    AppCoordinatorContext = 'default'

    Roles = @{
        Routine = @{
            Primary         = 'primary-model-low'
            Fallback        = 'secondary-model-low'
            ReasoningEffort = 'xhigh'
        }
        Standard = @{
            Primary         = 'primary-model-mid'
            Fallback        = 'secondary-model-mid'
            ReasoningEffort = 'xhigh'
        }
        Deep = @{
            Primary         = 'primary-model-high'
            Fallback        = 'primary-model-mid'
            ReasoningEffort = 'high'
        }
        Independent = @{
            Primary         = 'secondary-model-high'
            Fallback        = 'secondary-model-mid'
            ReasoningEffort = 'xhigh'
        }
        WazaExecutor = 'primary-model-low'
        WazaJudge    = 'primary-model-mid'
    }

    # Closed, committed agent -> host map. Host is NOT inferable from folder layout:
    # "anything under plugins/autopilot/ is CLI" silently misclassifies the next CLI
    # agent added elsewhere. Any agent file whose frontmatter `name` is absent from
    # this map is a hard error, never a silent default.
    AgentHosts = @{
        'autopilot'                        = 'Cli'
        'terminal-feedback-analyzer'       = 'Cli'

        'cr'                               = 'VSCode'
        'cr-security'                      = 'VSCode'
        'cr-correctness-reliability'       = 'VSCode'
        'cr-architecture-patterns'         = 'VSCode'
        'cr-performance'                   = 'VSCode'
        'cr-testing-evidence'              = 'VSCode'
        'cr-maintainability-consistency'   = 'VSCode'
        'cr-operability-observability'     = 'VSCode'

        'dr'                               = 'VSCode'
        'dr-security'                      = 'VSCode'
        'dr-correctness-reliability'       = 'VSCode'
        'dr-architecture-patterns'         = 'VSCode'
        'dr-performance'                   = 'VSCode'
        'dr-testing-evidence'              = 'VSCode'
        'dr-maintainability-consistency'   = 'VSCode'
        'dr-operability-observability'     = 'VSCode'
    }

    # Replacement slots retain their public aliases. Equal resolved host bindings are
    # not availability fallbacks: stop if the selected model is unavailable, rather than retry by alias.
    Fallback = @{
        VSCode = 'secondary-model-mid'
        Cli    = 'secondary-model-mid'
    }

    # Providers that are unavailable to the operator must not appear anywhere in an
    # agent file — not in frontmatter, prose, or a dispatch roster.
    DeniedPatterns = @(
        '(?i)anthropic|claude'
    )
}
