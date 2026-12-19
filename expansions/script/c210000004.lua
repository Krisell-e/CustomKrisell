--Swampnemic Quimiotaxis
--Mágica Normal
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Selecciona 1 monstruo Aqua de Nivel 3 o inferior que controles;
         Invoca de Modo Especial, desde tu Deck, 1 monstruo Aqua con el mismo ATK, DEF y Nivel ORIGINALES que ese objetivo,
         pero destiérralo durante la End Phase, y además no puedes Invocar monstruos de Modo Especial
         por el resto de este turno, excepto monstruos Aqua.
         (Solo puedes activar 1 "Swampnemic Quimiotaxis" por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetCountLimit(1,id)
    e1:SetTarget(s.sptg)
    e1:SetOperation(s.spop)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Si un Monstruo de Fusión Aqua que controlas fuera a ser destruido
         en batalla o por efecto de una carta, mientras esta carta está en tu Cementerio:
         puedes desterrar esta carta en su lugar. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
    e2:SetCode(EFFECT_DESTROY_REPLACE)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetTarget(s.reptg)
    e2:SetOperation(s.repop)
    e2:SetValue(1)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1: Seleccionar Aqua → Invocar Aqua desde Deck con mismos stats ORIGINALES → Desterrar + Restricción
-- ============================================

-- Filter del objetivo en el Campo
function s.tgfilter(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsLevelBelow(3)
end

-- Filter del Deck: debe ser Aqua y tener los mismos ATK/DEF/Nivel ORIGINALES
function s.deckfilter(c,e,tp,atk,def,lv)
    return c:IsRace(RACE_AQUA)
        and c:GetBaseAttack()==atk and c:GetBaseDefense()==def and c:GetOriginalLevel()==lv
        and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end

-- ¿Existe en el Deck al menos 1 monstruo que combine con los stats originales de tc?
function s.hasmatch(tc,e,tp)
    return Duel.IsExistingMatchingCard(s.deckfilter,tp,LOCATION_DECK,0,1,nil,e,tp,
        tc:GetBaseAttack(),tc:GetBaseDefense(),tc:GetOriginalLevel())
end

-- Target
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then
        -- Solo permite seleccionar objetivos que realmente tengan pareja en el Deck
        return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp)
            and s.tgfilter(chkc) and s.hasmatch(chkc,e,tp)
    end
    if chk==0 then
        -- Condiciones de activación:
        -- 1) Hay zona disponible
        -- 2) Existe al menos 1 monstruo Aqua Nivel<=3 en campo
        --    con una carta compatible en el Deck (stats originales)
        if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return false end
        local g=Duel.GetMatchingGroup(s.tgfilter,tp,LOCATION_MZONE,0,nil)
        for tc in g:Iter() do
            if s.hasmatch(tc,e,tp) then return true end
        end
        return false
    end
    -- Al seleccionar, solo se podrán elegir objetivos con pareja en el Deck
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
    Duel.SelectTarget(tp,function(c) return s.tgfilter(c) and s.hasmatch(c,e,tp) end,
        tp,LOCATION_MZONE,0,1,1,nil)
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_DECK)
end

-- Operation
function s.spop(e,tp,eg,ep,ev,re,r,rp)
    local tg=Duel.GetFirstTarget()
    if not tg or not tg:IsRelateToEffect(e) or not s.tgfilter(tg) then return end
    -- ATK, DEF y Nivel ORIGINALES (no afectados por efectos en el campo)
    local atk=tg:GetBaseAttack()
    local def=tg:GetBaseDefense()
    local lv=tg:GetOriginalLevel()

    if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectMatchingCard(tp,s.deckfilter,tp,LOCATION_DECK,0,1,1,nil,e,tp,atk,def,lv)
    local tc=g:GetFirst()
    if tc then
        Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)

        -- Desterrar al final del turno
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
        e1:SetCode(EVENT_PHASE+PHASE_END)
        e1:SetRange(LOCATION_MZONE)
        e1:SetCountLimit(1)
        e1:SetOperation(s.rmop)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e1)

        -- Restricción: no Special Summon excepto Aqua + HINT visible al pasar el mouse
        local e2=Effect.CreateEffect(e:GetHandler())
        e2:SetType(EFFECT_TYPE_FIELD)
        e2:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
        e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CLIENT_HINT)
        e2:SetDescription(aux.Stringid(id,0))  -- Lee el texto de str1 en tu .cdb
        e2:SetTargetRange(1,0)
        e2:SetTarget(s.splimit)
        e2:SetReset(RESET_PHASE+PHASE_END)
        Duel.RegisterEffect(e2,tp)
    end
end

-- Desterrar el monstruo invocado
function s.rmop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Remove(e:GetHandler(),POS_FACEUP,REASON_EFFECT)
end

-- Restricción: solo Aqua
function s.splimit(e,c)
    return not c:IsRace(RACE_AQUA)
end

-- ============================================
-- EFECTO 2: Reemplazo de destrucción desde el Cementerio
-- ============================================

-- Filter: monstruo Aqua Fusion que controlas que sería destruido
function s.repfilter(c,tp)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION)
        and c:IsControler(tp) and c:IsLocation(LOCATION_MZONE)
        and c:IsReason(REASON_BATTLE+REASON_EFFECT) and not c:IsReason(REASON_REPLACE)
end

-- Target del reemplazo
function s.reptg(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return eg:IsExists(s.repfilter,1,nil,tp) and c:IsAbleToRemove()
    end
    return Duel.SelectEffectYesNo(tp,c,96)
end

-- Operation: desterrar esta carta en vez de destruir
function s.repop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Remove(e:GetHandler(),POS_FACEUP,REASON_EFFECT+REASON_REPLACE)
end