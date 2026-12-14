<#-- Connexion (maquette US02). Reprend login.ftl du thème "base", sans ce que notre realm n'utilise pas
     (réseaux sociaux, passkeys, « se souvenir de moi »). -->
<#import "template.ftl" as layout>
<#assign erreurSaisie = messagesPerField.existsError('username','password')>
<@layout.registrationLayout displayMessage=!erreurSaisie displayInfo=realm.registrationAllowed && !registrationDisabled??; section>
    <#if section = "header">
        ${msg("loginAccountTitle")}
    <#elseif section = "form">
        <p class="cc-sous-titre">${msg("ccConnexionSousTitre")}</p>

        <form id="kc-form-login" onsubmit="login.disabled = true; return true;" action="${url.loginAction}" method="post">
            <#if !usernameHidden??>
                <div class="${properties.kcFormGroupClass!}">
                    <label for="username" class="${properties.kcLabelClass!}">${msg("email")}</label>
                    <input id="username" class="${properties.kcInputClass!}" name="username" value="${(login.username!'')}"
                           type="text" inputmode="email" autocapitalize="none" autocomplete="username" dir="ltr" autofocus
                           <#if erreurSaisie>aria-invalid="true" aria-describedby="input-error"</#if>/>
                </div>
            </#if>

            <div class="${properties.kcFormGroupClass!}">
                <label for="password" class="${properties.kcLabelClass!}">${msg("password")}</label>
                <div class="${properties.kcInputGroup!}" dir="ltr">
                    <input id="password" class="${properties.kcInputClass!}" name="password" type="password"
                           autocomplete="current-password"
                           <#if erreurSaisie>aria-invalid="true" aria-describedby="input-error"</#if>/>
                    <button class="${properties.kcFormPasswordVisibilityButtonClass!}" type="button"
                            aria-label="${msg('showPassword')}" aria-controls="password" data-password-toggle
                            data-icon-show="${properties.kcFormPasswordVisibilityIconShow!}" data-icon-hide="${properties.kcFormPasswordVisibilityIconHide!}"
                            data-label-show="${msg('showPassword')}" data-label-hide="${msg('hidePassword')}">
                        <i class="${properties.kcFormPasswordVisibilityIconShow!}" aria-hidden="true"></i>
                    </button>
                </div>
                <#if erreurSaisie>
                    <span id="input-error" class="${properties.kcInputErrorMessageClass!}" aria-live="polite">
                        ${kcSanitize(messagesPerField.getFirstError('username','password'))?no_esc}
                    </span>
                </#if>
            </div>

            <input type="hidden" name="credentialId" <#if auth.selectedCredential?has_content>value="${auth.selectedCredential}"</#if>/>
            <input class="${properties.kcButtonClass!} ${properties.kcButtonPrimaryClass!}" name="login" id="kc-login" type="submit" value="${msg("doLogIn")}"/>
        </form>

        <#if realm.resetPasswordAllowed>
            <p class="cc-liens"><a href="${url.loginResetCredentialsUrl}">${msg("doForgotPassword")}</a></p>
        </#if>
        <script type="module" src="${url.resourcesPath}/js/passwordVisibility.js"></script>
    <#elseif section = "info">
        <a href="${url.registrationUrl}">${msg("noAccount")} ${msg("ccCreerCompte")}</a>
    </#if>
</@layout.registrationLayout>
