<#-- Mot de passe oublié : même présentation que la page de connexion (texte, champ, bouton, retour). -->
<#import "template.ftl" as layout>
<#assign erreurSaisie = messagesPerField.existsError('username')>
<@layout.registrationLayout displayMessage=!erreurSaisie; section>
    <#if section = "header">
        ${msg("emailForgotTitle")}
    <#elseif section = "form">
        <p class="cc-sous-titre">${msg("emailInstruction")}</p>

        <form id="kc-reset-password-form" action="${url.loginAction}" method="post">
            <div class="${properties.kcFormGroupClass!}">
                <label for="username" class="${properties.kcLabelClass!}">${msg("email")}</label>
                <input id="username" name="username" class="${properties.kcInputClass!}" value="${(auth.attemptedUsername!'')}"
                       type="text" inputmode="email" autocapitalize="none" autocomplete="username" dir="ltr" autofocus
                       <#if erreurSaisie>aria-invalid="true" aria-describedby="input-error-username"</#if>/>
                <#if erreurSaisie>
                    <span id="input-error-username" class="${properties.kcInputErrorMessageClass!}" aria-live="polite">
                        ${kcSanitize(messagesPerField.get('username'))?no_esc}
                    </span>
                </#if>
            </div>
            <input class="${properties.kcButtonClass!} ${properties.kcButtonPrimaryClass!}" type="submit" value="${msg("doSubmit")}"/>
        </form>

        <p class="cc-liens"><a href="${url.loginUrl}">${kcSanitize(msg("backToLogin"))?no_esc}</a></p>
    </#if>
</@layout.registrationLayout>
