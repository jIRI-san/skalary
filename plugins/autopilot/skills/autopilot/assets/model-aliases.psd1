@{
    # Single source of truth for model aliases and the host identifiers they resolve to.
    # Skills and operator-facing configuration use aliases. Only host-facing generated
    # bindings use concrete provider model names. DesiredFusionTier is a recommendation,
    # not a host request: Cli retains direct native/Waza bindings until a consumer can
    # express an evidenced tier request with separate effort/context.
    #
    # Two host formats exist and are NEVER inferred from one another:
    #   * VS Code-hosted agents use the qualified `Model Name (vendor)` form.
    #   * Copilot CLI and waza use a bare slug.

    # Native task retention: DesiredFusionTier expresses desired Standard for low aliases and
    # High for mid/high aliases, but the observed native task API has no exact Standard/High tier pair.
    # For native task model, resolve the alias's .Cli binding: gpt-6.1-sol; desired Fusion is not
    # applied on this route. Preserve role-owned reasoning_effort and context_tier, including absence.
    # Do not send CLI-only fusion/--fusion-tier, invent fusion_tier, or reinterpret hydrafusion.
    # Retention is a compatibility decision, not a failure-time model substitution. Effective routing
    # remains unknown without runtime evidence. App kickoff profiles are separate from native tasks and Waza.

    ManifestVersion = 2

    Aliases = @{
        'primary-model-low' = @{
            DesiredFusionTier = 'standard'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
        }
        'primary-model-mid' = @{
            DesiredFusionTier = 'high'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
            AppKickoff = @{
                model            = 'gpt-6.2-sol'
                reasoning_effort = 'xhigh'
                context_tier     = 'long_context'
            }
        }
        'primary-model-high' = @{
            DesiredFusionTier = 'high'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
            AppKickoff = @{
                model            = 'gpt-6.2-sol'
                reasoning_effort = 'xhigh'
                context_tier     = 'long_context'
            }
        }
        'secondary-model-low' = @{
            DesiredFusionTier = 'standard'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
        }
        'secondary-model-mid' = @{
            DesiredFusionTier = 'high'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
        }
        'secondary-model-high' = @{
            DesiredFusionTier = 'high'
            Cli    = 'gpt-6.1-sol'
            VSCode = 'GPT-6.1 Sol (copilot)'
        }
    }

    AppKickoffRoles = @{
        Implementor = 'primary-model-mid'
        Coordinator = 'primary-model-high'
        Finalizer   = 'primary-model-high'
    }

    Roles = @{
        Routine = @{
            Primary         = 'primary-model-low'
            Fallback        = 'secondary-model-low'
            ReasoningEffort = 'medium'
        }
        Standard = @{
            Primary         = 'primary-model-mid'
            Fallback        = 'secondary-model-mid'
            ReasoningEffort = 'high'
        }
        Deep = @{
            Primary         = 'primary-model-high'
            Fallback        = 'primary-model-mid'
            ReasoningEffort = 'high'
        }
        Independent = @{
            Primary         = 'secondary-model-high'
            Fallback        = 'secondary-model-mid'
            ReasoningEffort = 'high'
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
    # not availability fallbacks: stop if Sol is unavailable, rather than retry by alias.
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
