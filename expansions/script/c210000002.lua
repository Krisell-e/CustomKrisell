--Eritrocite Swampnemic
--Monstruo de Efecto | AGUA | Aqua | Nivel 3 | ATK 1000 / DEF 1000
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Si esta carta es Invocada de Modo Normal o Especial:
         puedes añadir a tu mano 1 carta "Swampnemic" en tu Deck, excepto "Eritrocite Swampnemic",
         y después, si es una carta Mágica o Trampa, puedes Colocarla desde tu mano.
         (Solo puedes usar este efecto de "Eritrocite Swampnemic" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SEARCH+CATEGORY_TOHAND)
    e1:SetType(EFFECT_TYPE_TRIGGER_O+EFFECT_TYPE_SINGLE)
    e1:SetProperty(EFFECT_FLAG_DELAY)
    e1:SetCode(EVENT_SUMMON_SUCCESS)
    e1:SetCountLimit(1,{id,0})
    e1:SetTarget(s.thtg)
    e1:SetOperation(s.thop)
    c:RegisterEffect(e1)

    local e2=e1:Clone()
    e2:SetCode(EVENT_SPSUMMON_SUCCESS)
    c:RegisterEffect(e2)

    --[[ Efecto 2: Cuando un monstruo Aqua es Invocado de Modo Especial en cualquier lado del Campo,
         mientras esta carta está en tu Cementerio: puedes Invocar esta carta de Modo Especial.
         (Solo puedes usar este efecto de "Eritrocite Swampnemic" una vez por turno.) ]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,1))
    e3:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e3:SetType(EFFECT_TYPE_TRIGGER_O+EFFECT_TYPE_FIELD)
    e3:SetProperty(EFFECT_FLAG_DELAY)
    e3:SetCode(EVENT_SPSUMMON_SUCCESS)
    e3:SetRange(LOCATION_GRAVE)
    e3:SetCountLimit(1,{id,1})
    e3:SetCondition(s.spcon)
    e3:SetTarget(s.sptg)
    e3:SetOperation(s.spop)
    c:RegisterEffect(e3)
end

-- ============================================
-- EFECTO 1: Buscar Swampnemic → Colocar si es Spell/Trap
-- ============================================

-- Filter: carta Swampnemonic en el Deck, excepto esta carta
function s.thfilter(c)
    return c:IsSetCard(0x1389) and not c:IsCode(id) and c:IsAbleToHand()
end

-- Target
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
end

-- Operation
function s.thop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,s.thfilter,tp,LOCATION_DECK,0,1,1,nil)
    if #g>0 then
        local tc=g:GetFirst()
        if Duel.SendtoHand(g,nil,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_HAND) then
            Duel.ConfirmCards(1-tp,g)
            -- Después de añadir: si es Mágica o Trampa, preguntar si quiere Colocarla
            if tc:IsType(TYPE_SPELL+TYPE_TRAP) and Duel.GetLocationCount(tp,LOCATION_SZONE)>0
               and Duel.SelectYesNo(tp,aux.Stringid(id,2)) then
                Duel.SSet(tp,tc)
                -- Permitir activación este turno
                if tc:IsType(TYPE_TRAP) then
                    local e1=Effect.CreateEffect(e:GetHandler())
                    e1:SetType(EFFECT_TYPE_SINGLE)
                    e1:SetCode(EFFECT_TRAP_ACT_IN_SET_TURN)
                    e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
                    e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
                    tc:RegisterEffect(e1)
                elseif tc:IsQuickPlaySpell() then
                    local e1=Effect.CreateEffect(e:GetHandler())
                    e1:SetType(EFFECT_TYPE_SINGLE)
                    e1:SetCode(EFFECT_QP_ACT_IN_SET_TURN)
                    e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
                    e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
                    tc:RegisterEffect(e1)
                end
            end
        end
    end
end

-- ============================================
-- EFECTO 2: Invocar desde Cementerio cuando un Aqua es SPSummoned
-- ============================================

-- Condition: en el grupo de invocados hay al menos 1 monstruo Aqua
function s.spcon(e,tp,eg,ep,ev,re,r,rp)
    return eg:IsExists(s.aquafilter,1,nil)
end

function s.aquafilter(c)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_MONSTER)
end

-- Target
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
           and e:GetHandler():IsCanBeSpecialSummoned(e,0,tp,false,false)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,e:GetHandler(),1,0,0)
end

-- Operation
function s.spop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if c:IsRelateToEffect(e) then
        Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)
    end
end
